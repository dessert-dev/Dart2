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

  /// Identifies the line: tour id + departure day.
  String get key => '${tour.id}@${date.year}-${date.month}-${date.day}';

  double get total => tour.price * travelers;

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
