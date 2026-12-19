import 'package:equatable/equatable.dart';

import 'tour.dart';

/// One line of the booking basket: a tour, a departure date and the number
/// of travelers. The same tour on the same date is always one line.
class BookingItem extends Equatable {
  static const int minTravelers = 1;
  static const int maxTravelers = 10;

  final Tour tour;
  final DateTime date;
  final int travelers;

  const BookingItem({
    required this.tour,
    required this.date,
    this.travelers = 1,
  });

  /// Identifies a departure: tour id + day. The basket line and the seats
  /// of the trips use the same key.
  static String keyFor(int tourId, DateTime date) =>
      '$tourId@${date.year}-${date.month}-${date.day}';

  String get key => keyFor(tour.id, date);

  double get total => tour.price * travelers;

  /// Can this departure still be booked? Bookings close the day before:
  /// the earliest date offered is tomorrow (see [Tour.upcomingDates]).
  bool isBookable({DateTime? now}) {
    final today = now ?? DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    return !DateTime(date.year, date.month, date.day).isBefore(tomorrow);
  }

  BookingItem copyWith({int? travelers}) => BookingItem(
    tour: tour,
    date: date,
    travelers: (travelers ?? this.travelers).clamp(minTravelers, maxTravelers),
  );

  Map<String, dynamic> toJson() => {
    'tour': tour.toJson(),
    'date': date.toIso8601String(),
    'travelers': travelers,
  };

  factory BookingItem.fromJson(Map<String, dynamic> json) => BookingItem(
    tour: Tour.fromJson(
      (json['tour'] as Map?)?.cast<String, dynamic>() ?? const {},
    ),
    date: DateTime.tryParse('${json['date']}') ?? DateTime.now(),
    travelers: ((json['travelers'] as num?)?.toInt() ?? 1).clamp(
      minTravelers,
      maxTravelers,
    ),
  );

  @override
  List<Object?> get props => [key, travelers];
}
