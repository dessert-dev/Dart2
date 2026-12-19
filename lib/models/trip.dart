import 'booking_item.dart';

/// Where a trip is in time.
enum TripStatus {
  /// Before the first departure: it can still be cancelled.
  upcoming,

  /// Between the first departure and the last tour day.
  inProgress,

  /// After the last tour day: only history.
  completed,
}

/// A confirmed booking: what was in the basket at checkout.
class Trip {
  /// Short code shown to the traveler, e.g. ST-4821.
  final String code;
  final List<BookingItem> items;
  final DateTime bookedAt;

  /// What was paid (tours + service fee), fixed at checkout.
  final double paid;

  const Trip({
    required this.code,
    required this.items,
    required this.bookedAt,
    required this.paid,
  });

  double get total => items.fold(0, (sum, i) => sum + i.total);

  int get travelers => items.fold(0, (sum, i) => sum + i.travelers);

  /// The earliest departure of the trip.
  DateTime get firstDeparture =>
      items.map((i) => _day(i.date)).reduce((a, b) => a.isBefore(b) ? a : b);

  /// The last day of the longest tour: a 3-day tour leaving on the 10th
  /// ends on the 12th.
  DateTime get lastDay => items
      .map(
        (i) =>
            DateTime(i.date.year, i.date.month, i.date.day + i.tour.days - 1),
      )
      .reduce((a, b) => a.isAfter(b) ? a : b);

  TripStatus status({DateTime? now}) {
    final today = _day(now ?? DateTime.now());
    if (today.isBefore(firstDeparture)) return TripStatus.upcoming;
    if (!today.isAfter(lastDay)) return TripStatus.inProgress;
    return TripStatus.completed;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  Map<String, dynamic> toJson() => {
    'code': code,
    'bookedAt': bookedAt.toIso8601String(),
    'paid': paid,
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory Trip.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((m) => BookingItem.fromJson(m.cast<String, dynamic>()))
        .toList();
    final total = items.fold<double>(0, (sum, i) => sum + i.total);
    return Trip(
      code: json['code'] as String? ?? 'ST-0000',
      bookedAt: DateTime.tryParse('${json['bookedAt']}') ?? DateTime.now(),
      items: items,
      // Older saves had no "paid": tours + 5% fee, as at checkout.
      paid:
          (json['paid'] as num?)?.toDouble() ??
          total + (total * 0.05).roundToDouble(),
    );
  }
}
