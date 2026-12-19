import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/booking_item.dart';
import '../models/tour.dart';
import '../models/trip.dart';
import '../services/storage_keys.dart';
import 'json_list_store.dart';

/// Confirmed bookings ("My trips"), saved on the device.
///
/// The trips also decide the free seats: a booked seat is no longer free,
/// and cancelling a trip gives its seats back.
class TripsProvider extends ChangeNotifier {
  final JsonListStore<Trip> _store;
  final Random _random;

  TripsProvider(SharedPreferences prefs, {Random? random})
    : _random = random ?? Random(),
      _store = JsonListStore(
        prefs: prefs,
        key: StorageKeys.trips,
        fromJson: Trip.fromJson,
        toJson: (t) => t.toJson(),
      ) {
    _trips = _store.load();
  }

  List<Trip> _trips = [];

  /// Newest booking first.
  List<Trip> get trips => List.unmodifiable(_trips);
  int get count => _trips.length;

  // ------------------------------------------------------------------ seats

  /// Seats this user already booked on one departure.
  int bookedSeats(int tourId, DateTime date) {
    final key = BookingItem.keyFor(tourId, date);
    var seats = 0;
    for (final trip in _trips) {
      for (final item in trip.items) {
        if (item.key == key) seats += item.travelers;
      }
    }
    return seats;
  }

  /// Seats still free on a departure: the demo availability minus the
  /// seats booked in "My trips". 0 = sold out.
  int seatsLeft(Tour tour, DateTime date) =>
      (tour.baseSpots(date) - bookedSeats(tour.id, date)).clamp(
        0,
        tour.groupSize,
      );

  /// True when every line fits into the seats that are still free.
  bool fits(List<BookingItem> items) =>
      items.every((i) => i.travelers <= seatsLeft(i.tour, i.date));

  // ------------------------------------------------------------- bookings

  /// Turns the basket into a confirmed trip. Returns null (and books
  /// nothing) when a line no longer fits into the free seats.
  Trip? book(List<BookingItem> items, {required double paid}) {
    if (items.isEmpty || !fits(items)) return null;
    final trip = Trip(
      code: _newCode(),
      items: List.unmodifiable(items),
      bookedAt: DateTime.now(),
      paid: paid,
    );
    _trips = [trip, ..._trips];
    _commit();
    return trip;
  }

  /// Cancels a trip: its seats become free again.
  void cancel(Trip trip) {
    _trips = _trips.where((t) => t.code != trip.code).toList();
    _commit();
  }

  /// UNDO of a cancel. Refused (false) when the seats were taken again in
  /// the meantime, so a departure is never overbooked.
  bool restore(Trip trip, int index) {
    if (_trips.any((t) => t.code == trip.code)) return true;
    if (!fits(trip.items)) return false;
    _trips = [..._trips]..insert(index.clamp(0, _trips.length), trip);
    _commit();
    return true;
  }

  /// ST-1000 ... ST-9999, never the code of another trip.
  String _newCode() {
    while (true) {
      final code = 'ST-${1000 + _random.nextInt(9000)}';
      if (!_trips.any((t) => t.code == code)) return code;
    }
  }

  void _commit() {
    notifyListeners();
    _store.save(_trips);
  }
}
