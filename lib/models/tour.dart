import 'package:equatable/equatable.dart';

/// Tour categories. [key] is the value used in the JSON and in the
/// `?category=` query parameter.
enum TourCategory {
  mountains('mountains', 'Mountains'),
  lakes('lakes', 'Lakes'),
  canyons('canyons', 'Canyons'),
  steppe('steppe', 'Steppe'),
  cities('cities', 'Cities'),
  culture('culture', 'Culture');

  const TourCategory(this.key, this.label);

  final String key;
  final String label;

  /// Unknown values fall back to [steppe] instead of crashing.
  static TourCategory fromKey(Object? key) => TourCategory.values.firstWhere(
    (c) => c.key == key,
    orElse: () => TourCategory.steppe,
  );
}

/// One tour of the catalog (LW10: built with a safe [Tour.fromJson]).
class Tour extends Equatable {
  final int id;
  final String title;
  final String region;
  final TourCategory category;
  final int days;

  /// Price per traveler, in tenge.
  final double price;

  /// Price before the discount, if the tour is on sale.
  final double? oldPrice;
  final double rating;
  final int reviews;

  /// Badge shown on the grid card: HOT, NEW, -15% ... or null.
  final String? badge;
  final String difficulty;
  final double lat;
  final double lon;

  /// Days of the week with a departure (1 = Monday ... 7 = Sunday).
  final List<int> weekdays;
  final int groupSize;
  final String description;
  final List<String> highlights;
  final List<String> includes;

  const Tour({
    required this.id,
    required this.title,
    required this.region,
    required this.category,
    required this.days,
    required this.price,
    this.oldPrice,
    required this.rating,
    required this.reviews,
    this.badge,
    required this.difficulty,
    required this.lat,
    required this.lon,
    required this.weekdays,
    required this.groupSize,
    required this.description,
    this.highlights = const [],
    this.includes = const [],
  });

  /// Never throws on a missing or badly typed field: every value has a
  /// default. Numbers go through `num` because JSON gives `18000` (int) for
  /// one tour and `4.9` (double) for another.
  factory Tour.fromJson(Map<String, dynamic> json) {
    double toDouble(Object? v, [double fallback = 0]) =>
        v is num ? v.toDouble() : double.tryParse('$v') ?? fallback;
    int toInt(Object? v, [int fallback = 0]) =>
        v is num ? v.toInt() : int.tryParse('$v') ?? fallback;
    List<String> toStrings(Object? v) =>
        v is List ? v.map((e) => '$e').toList() : const [];

    final weekdays = json['weekdays'] is List
        ? (json['weekdays'] as List)
              .map((e) => toInt(e))
              .where((d) => d >= 1 && d <= 7)
              .toList()
        : <int>[];
    final badge = json['badge'];
    final oldPrice = json['oldPrice'];

    return Tour(
      id: toInt(json['id']),
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? (json['title'] as String).trim()
          : 'Untitled tour',
      region: json['region'] as String? ?? 'Kazakhstan',
      category: TourCategory.fromKey(json['category']),
      days: toInt(json['days'], 1).clamp(1, 30),
      price: toDouble(json['price']),
      oldPrice: oldPrice == null ? null : toDouble(oldPrice),
      rating: toDouble(json['rating']).clamp(0, 5).toDouble(),
      reviews: toInt(json['reviews']),
      badge: badge is String && badge.isNotEmpty ? badge : null,
      difficulty: json['difficulty'] as String? ?? 'Easy',
      lat: toDouble(json['lat']),
      lon: toDouble(json['lon']),
      // No schedule in the data: assume weekend departures.
      weekdays: weekdays.isEmpty ? const [6, 7] : weekdays,
      groupSize: toInt(json['groupSize'], 12),
      description: json['description'] as String? ?? '',
      highlights: toStrings(json['highlights']),
      includes: toStrings(json['includes']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'region': region,
    'category': category.key,
    'days': days,
    'price': price,
    'oldPrice': oldPrice,
    'rating': rating,
    'reviews': reviews,
    'badge': badge,
    'difficulty': difficulty,
    'lat': lat,
    'lon': lon,
    'weekdays': weekdays,
    'groupSize': groupSize,
    'description': description,
    'highlights': highlights,
    'includes': includes,
  };

  String get durationLabel => days == 1 ? '1 day' : '$days days';

  /// The next [count] departure dates, starting tomorrow.
  List<DateTime> upcomingDates({DateTime? from, int count = 6}) {
    final start = from ?? DateTime.now();
    var day = DateTime(start.year, start.month, start.day + 1);
    final result = <DateTime>[];
    // 60 days is always enough: every tour leaves at least once a week.
    for (var i = 0; i < 60 && result.length < count; i++) {
      if (weekdays.contains(day.weekday)) result.add(day);
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return result;
  }

  /// Demo availability BEFORE this user's own bookings: the seats other
  /// travelers left free. A stable number for the same tour and date, so the
  /// screen does not change on every rebuild. The seats the user can still
  /// take are [TripsProvider.seatsLeft]: this number minus their trips.
  int baseSpots(DateTime date) {
    final seed = id * 31 + date.day * 7 + date.month * 13;
    return 2 + seed % (groupSize - 1).clamp(1, 30);
  }

  @override
  List<Object?> get props => [id];
}
