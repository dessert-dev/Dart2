import 'package:flutter_test/flutter_test.dart';
import 'package:steppe_trails/models/booking_item.dart';
import 'package:steppe_trails/models/diary_entry.dart';
import 'package:steppe_trails/models/tour.dart';
import 'package:steppe_trails/models/trip.dart';
import 'package:steppe_trails/utils/format.dart';

import 'helpers.dart';

void main() {
  group('Tour.fromJson', () {
    test('reads int and double numbers the same way', () {
      final a = Tour.fromJson(tourJson(1, price: 18000));
      final b = Tour.fromJson(tourJson(2, price: 18000.5));
      expect(a.price, 18000.0);
      expect(b.price, 18000.5);
    });

    test('never throws on missing or wrong fields', () {
      final t = Tour.fromJson(const {
        'id': '7',
        'price': 'abc',
        'category': 'moon',
      });
      expect(t.id, 7);
      expect(t.title, 'Untitled tour');
      expect(t.price, 0);
      expect(t.category, TourCategory.steppe);
      expect(t.weekdays, [6, 7]);
      expect(t.highlights, isEmpty);
    });

    test('survives a toJson / fromJson round trip', () {
      final t = tour(3, category: 'canyons', price: 24000);
      final copy = Tour.fromJson(t.toJson());
      expect(copy.title, t.title);
      expect(copy.category, TourCategory.canyons);
      expect(copy.price, 24000);
    });

    test('upcoming dates fall only on departure weekdays', () {
      final dates = tour(1).upcomingDates(from: DateTime(2027, 1, 4), count: 4);
      expect(dates, hasLength(4));
      expect(dates.every((d) => d.weekday == 6 || d.weekday == 7), isTrue);
      expect(dates.first, DateTime(2027, 1, 9)); // the first Saturday after
    });
  });

  test('BookingItem keeps travelers between 1 and 10', () {
    final item = BookingItem(tour: tour(1), date: DateTime(2027, 1, 9));
    expect(item.copyWith(travelers: 0).travelers, 1);
    expect(item.copyWith(travelers: 25).travelers, 10);
    expect(item.copyWith(travelers: 3).total, 30000);
  });

  test('Trip survives JSON and sums its lines', () {
    final trip = Trip(
      code: 'ST-1234',
      bookedAt: DateTime(2027, 1, 1),
      items: [
        BookingItem(tour: tour(1), date: DateTime(2027, 1, 9), travelers: 2),
        BookingItem(tour: tour(2, price: 5000), date: DateTime(2027, 1, 3)),
      ],
    );
    final copy = Trip.fromJson(trip.toJson());
    expect(copy.total, 25000);
    expect(copy.travelers, 3);
    expect(copy.firstDeparture, DateTime(2027, 1, 3));
  });

  test('DiaryEntry formats coordinates', () {
    final e = DiaryEntry(
      id: '1',
      photo: 'x.jpg',
      caption: 'Kolsai',
      lat: 42.98812,
      lon: 78.32455,
      createdAt: DateTime(2027),
    );
    expect(e.coordinatesLabel, '42.9881° N, 78.3246° E');
    expect(DiaryEntry.fromJson(e.toJson()).lat, 42.98812);
  });

  test('formatTenge groups thousands', () {
    expect(formatTenge(18000), '18\u00A0000\u00A0₸');
    expect(formatTenge(165000), '165\u00A0000\u00A0₸');
    expect(formatTenge(900), '900\u00A0₸');
  });
}
