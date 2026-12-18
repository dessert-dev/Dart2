import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/sort_mode.dart';
import '../../models/tour.dart';
import '../../services/api_exception.dart';
import '../../services/tour_service.dart';
import 'tour_event.dart';
import 'tour_state.dart';

/// LW12 homework: Loading / Loaded / Error only through the BLoC stream.
/// Search, filter and sort rules live here; the screen only sends events
/// and draws states.
class TourBloc extends Bloc<TourEvent, TourState> {
  /// LW8: pull-to-refresh lasts at least this long.
  static const refreshDelay = Duration(milliseconds: 1500);

  final TourService service;
  final Duration minRefresh;

  /// Number of the newest request: an older answer that arrives late (the
  /// user tapped another chip) is thrown away.
  int _request = 0;

  TourBloc(this.service, {this.minRefresh = refreshDelay})
    : super(const TourInitial()) {
    on<FetchToursEvent>((event, emit) => _load(emit, state.filters));
    on<FilterCategoryEvent>((event, emit) async {
      if (event.category == state.filters.category && state is TourLoaded) {
        return;
      }
      await _load(
        emit,
        state.filters.copyWith(
          category: event.category,
          clearCategory: event.category == null,
        ),
      );
    });
    on<RefreshToursEvent>((event, emit) async {
      await Future.wait([
        _load(emit, state.filters, keepList: true),
        Future<void>.delayed(minRefresh),
      ]);
      event.done?.complete();
    });
    on<SearchToursEvent>(
      (event, emit) =>
          _refilter(emit, state.filters.copyWith(query: event.query)),
    );
    on<SortToursEvent>(
      (event, emit) =>
          _refilter(emit, state.filters.copyWith(sort: event.mode)),
    );
  }

  Future<void> _load(
    Emitter<TourState> emit,
    TourFilters filters, {
    bool keepList = false,
  }) async {
    final request = ++_request;
    final current = state;
    final previous = current is TourLoaded ? current.tours : null;
    if (!keepList || previous == null) {
      emit(TourLoading(filters, previous: previous));
    }
    try {
      final tours = await service.fetchTours(category: filters.category);
      if (request != _request) return;
      emit(TourLoaded(filters, tours: tours, visible: apply(tours, filters)));
    } on ApiException catch (e) {
      if (request != _request) return;
      emit(TourError(filters, e.message));
    } catch (_) {
      if (request != _request) return;
      emit(TourError(filters, 'Something went wrong. Try again.'));
    }
  }

  void _refilter(Emitter<TourState> emit, TourFilters filters) {
    final current = state;
    switch (current) {
      case TourLoaded():
        emit(
          TourLoaded(
            filters,
            tours: current.tours,
            visible: apply(current.tours, filters),
          ),
        );
      case TourLoading():
        emit(TourLoading(filters, previous: current.previous));
      case TourError():
        emit(TourError(filters, current.message));
      case TourInitial():
        break;
    }
  }

  /// Search by title, region or category, then sort. Pure function: easy
  /// to test.
  static List<Tour> apply(List<Tour> tours, TourFilters filters) {
    final q = filters.query.trim().toLowerCase();
    final result = tours.where((t) {
      if (filters.category != null && t.category != filters.category) {
        return false;
      }
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.region.toLowerCase().contains(q) ||
          t.category.label.toLowerCase().contains(q);
    }).toList();

    int compare(Tour a, Tour b) => switch (filters.sort) {
      SortMode.popular => b.reviews.compareTo(a.reviews),
      SortMode.rating => b.rating.compareTo(a.rating),
      SortMode.priceLow => a.price.compareTo(b.price),
      SortMode.priceHigh => b.price.compareTo(a.price),
      SortMode.duration => a.days.compareTo(b.days),
    };
    result.sort((a, b) {
      final c = compare(a, b);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    return result;
  }
}
