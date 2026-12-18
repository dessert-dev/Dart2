/// One line of the packing list (LW11, Feature 3: persistent notes).
class PackingItem {
  final String id;
  final String title;
  final bool packed;
  final DateTime createdAt;

  const PackingItem({
    required this.id,
    required this.title,
    this.packed = false,
    required this.createdAt,
  });

  PackingItem copyWith({bool? packed}) => PackingItem(
    id: id,
    title: title,
    packed: packed ?? this.packed,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'packed': packed,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PackingItem.fromJson(Map<String, dynamic> json) => PackingItem(
    id: '${json['id']}',
    title: json['title'] as String? ?? '',
    packed: json['packed'] == true,
    createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
  );
}
