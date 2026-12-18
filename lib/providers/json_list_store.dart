import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Reads and writes a list of objects as one JSON string in prefs.
class JsonListStore<T> {
  final SharedPreferences prefs;
  final String key;
  final T Function(Map<String, dynamic>) fromJson;
  final Map<String, dynamic> Function(T) toJson;

  const JsonListStore({
    required this.prefs,
    required this.key,
    required this.fromJson,
    required this.toJson,
  });

  List<T> load() {
    final raw = prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((m) => fromJson(m.cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return []; // damaged data: start empty instead of crashing
    }
  }

  Future<void> save(List<T> items) =>
      prefs.setString(key, jsonEncode(items.map(toJson).toList()));
}
