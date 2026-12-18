import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../models/sort_mode.dart';
import '../../models/tour.dart';

/// LW12 homework: the catalog BLoC (the lab's ProductBloc).
sealed class TourEvent extends Equatable {
  const TourEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and the Retry button.
class FetchToursEvent extends TourEvent {
  const FetchToursEvent();
}

/// A category chip: loads `?category=<key>`; null = all tours.
class FilterCategoryEvent extends TourEvent {
  final TourCategory? category;
  const FilterCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}

/// Pull-to-refresh. [done] completes when the RefreshIndicator may stop.
class RefreshToursEvent extends TourEvent {
  final Completer<void>? done;
  const RefreshToursEvent([this.done]);
}

class SearchToursEvent extends TourEvent {
  final String query;
  const SearchToursEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class SortToursEvent extends TourEvent {
  final SortMode mode;
  const SortToursEvent(this.mode);

  @override
  List<Object?> get props => [mode];
}
