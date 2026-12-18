import 'booking_item.dart';

/// A confirmed booking: what was in the basket at checkout.
class Trip {
  /// Short code shown to the traveler, e.g. ST-4821.
  final String code;
  final List<BookingItem> items;
  final DateTime bookedAt;

  const Trip({required this.code, required this.items, required this.bookedAt});

  double get total => items.fold(0, (sum, i) => sum + i.total);

  int get travelers => items.fold(0, (sum, i) => sum + i.travelers);

  /// The earliest departure of the trip.
  DateTime get firstDeparture =>
      items.map((i) => i.date).reduce((a, b) => a.isBefore(b) ? a : b);

  Map<String, dynamic> toJson() => {
    'code': code,
    'bookedAt': bookedAt.toIso8601String(),
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    code: json['code'] as String? ?? 'ST-0000',
    bookedAt: DateTime.tryParse('${json['bookedAt']}') ?? DateTime.now(),
    items: (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map((m) => BookingItem.fromJson(m.cast<String, dynamic>()))
        .toList(),
  );
}
