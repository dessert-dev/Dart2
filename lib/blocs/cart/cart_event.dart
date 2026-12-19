import 'package:equatable/equatable.dart';

import '../../models/booking_item.dart';
import '../../models/tour.dart';

/// LW12: everything that can happen to the booking basket.
sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

/// Add a tour (the lab's AddProductEvent). The same tour on the same date
/// adds travelers to the existing line, never more than [limit] seats
/// (the free seats of that departure).
class AddTourEvent extends CartEvent {
  final Tour tour;
  final DateTime date;
  final int travelers;
  final int? limit;
  const AddTourEvent(this.tour, this.date, {this.travelers = 1, this.limit});

  @override
  List<Object?> get props => [tour, date, travelers, limit];
}

/// +1 / -1 traveler on one line: stays between 1 and [limit] (the free
/// seats), and never above 10.
class ChangeTravelersEvent extends CartEvent {
  final String key;
  final int delta;
  final int? limit;
  const ChangeTravelersEvent(this.key, this.delta, {this.limit});

  @override
  List<Object?> get props => [key, delta, limit];
}

class RemoveBookingEvent extends CartEvent {
  final String key;
  const RemoveBookingEvent(this.key);

  @override
  List<Object?> get props => [key];
}

/// UNDO of a swipe: puts the line back at its old position.
class RestoreBookingEvent extends CartEvent {
  final BookingItem item;
  final int index;
  const RestoreBookingEvent(this.item, this.index);

  @override
  List<Object?> get props => [item, index];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}

/// UNDO of Clear all.
class RestoreCartEvent extends CartEvent {
  final List<BookingItem> items;
  const RestoreCartEvent(this.items);

  @override
  List<Object?> get props => [items];
}
