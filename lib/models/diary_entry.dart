/// One page of the travel diary (LW13): photo, caption and GPS point.
class DiaryEntry {
  final String id;

  /// A file path on a phone, or a `data:` URL in a browser (a browser has
  /// no file system, so the compressed bytes are kept as base64).
  final String photo;
  final String caption;
  final double? lat;
  final double? lon;

  /// GPS accuracy in metres, as reported by the device.
  final double? accuracy;
  final DateTime createdAt;

  const DiaryEntry({
    required this.id,
    required this.photo,
    required this.caption,
    this.lat,
    this.lon,
    this.accuracy,
    required this.createdAt,
  });

  bool get hasLocation => lat != null && lon != null;

  /// 43.2389° N, 76.8897° E
  String get coordinatesLabel {
    if (!hasLocation) return 'No location';
    final ns = lat! >= 0 ? 'N' : 'S';
    final ew = lon! >= 0 ? 'E' : 'W';
    return '${lat!.abs().toStringAsFixed(4)}° $ns, '
        '${lon!.abs().toStringAsFixed(4)}° $ew';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'photo': photo,
    'caption': caption,
    'lat': lat,
    'lon': lon,
    'accuracy': accuracy,
    'createdAt': createdAt.toIso8601String(),
  };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: '${json['id']}',
    photo: json['photo'] as String? ?? '',
    caption: json['caption'] as String? ?? '',
    lat: (json['lat'] as num?)?.toDouble(),
    lon: (json['lon'] as num?)?.toDouble(),
    accuracy: (json['accuracy'] as num?)?.toDouble(),
    createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
  );
}
