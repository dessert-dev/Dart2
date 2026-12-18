import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/booking_item.dart';
import '../models/trip.dart';
import '../services/storage_keys.dart';
import 'json_list_store.dart';

/// Confirmed bookings ("My trips"), saved on the device.
class TripsProvider extends ChangeNotifier {
  final JsonListStore<Trip> _store;

  TripsProvider(SharedPreferences prefs)
    : _store = JsonListStore(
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

  /// Turns the basket into a confirmed trip and returns it.
  Trip book(List<BookingItem> items) {
    final trip = Trip(
      code: 'ST-${1000 + Random().nextInt(9000)}',
      items: List.of(items),
      bookedAt: DateTime.now(),
    );
    _trips = [trip, ..._trips];
    _commit();
    return trip;
  }

  void cancel(Trip trip) {
    _trips = _trips.where((t) => t.code != trip.code).toList();
    _commit();
  }

  void restore(Trip trip, int index) {
    if (_trips.any((t) => t.code == trip.code)) return;
    _trips = [..._trips]..insert(index.clamp(0, _trips.length), trip);
    _commit();
  }

  void _commit() {
    notifyListeners();
    _store.save(_trips);
  }
}
