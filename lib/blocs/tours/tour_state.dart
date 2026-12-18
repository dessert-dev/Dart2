import 'package:equatable/equatable.dart';

import '../../models/sort_mode.dart';
import '../../models/tour.dart';

/// Filters the screen shows in every state (chips, sort menu, search box).
class TourFilters extends Equatable {
  final TourCategory? category;
  final String query;
  final SortMode sort;

  const TourFilters({
    this.category,
    this.query = '',
    this.sort = SortMode.popular,
  });

  TourFilters copyWith({
    TourCategory? category,
    bool clearCategory = false,
    String? query,
    SortMode? sort,
  }) => TourFilters(
    category: clearCategory ? null : category ?? this.category,
    query: query ?? this.query,
    sort: sort ?? this.sort,
  );

  @override
  List<Object?> get props => [category, query, sort];
}

sealed class TourState extends Equatable {
  final TourFilters filters;
  const TourState(this.filters);

  @override
  List<Object?> get props => [filters];
}

class TourInitial extends TourState {
  const TourInitial() : super(const TourFilters());
}

/// Loading. [previous] is the list that was on screen (a category switch
/// keeps it visible under a thin progress bar instead of a blank spinner).
class TourLoading extends TourState {
  final List<Tour>? previous;
  const TourLoading(super.filters, {this.previous});

  @override
  List<Object?> get props => [filters, previous];
}

class TourLoaded extends TourState {
  /// Everything the server returned for the category.
  final List<Tour> tours;

  /// [tours] after the search query and the sort order.
  final List<Tour> visible;

  const TourLoaded(super.filters, {required this.tours, required this.visible});

  @override
  List<Object?> get props => [filters, tours, visible];
}

class TourError extends TourState {
  final String message;
  const TourError(super.filters, this.message);

  @override
  List<Object?> get props => [filters, message];
}
