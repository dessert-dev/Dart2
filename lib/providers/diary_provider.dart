import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/diary_entry.dart';
import '../services/storage_keys.dart';
import 'json_list_store.dart';

/// LW13: the travel diary feed, saved on the device (works offline).
class DiaryProvider extends ChangeNotifier {
  final JsonListStore<DiaryEntry> _store;

  DiaryProvider(SharedPreferences prefs)
    : _store = JsonListStore(
        prefs: prefs,
        key: StorageKeys.diary,
        fromJson: DiaryEntry.fromJson,
        toJson: (e) => e.toJson(),
      ) {
    _entries = _store.load();
  }

  List<DiaryEntry> _entries = [];

  /// Newest first.
  List<DiaryEntry> get entries => List.unmodifiable(_entries);
  int get count => _entries.length;

  void add(DiaryEntry entry) {
    _entries = [entry, ..._entries];
    _commit();
  }

  void remove(String id) {
    _entries = _entries.where((e) => e.id != id).toList();
    _commit();
  }

  void restore(DiaryEntry entry, int index) {
    if (_entries.any((e) => e.id == entry.id)) return;
    _entries = [..._entries]..insert(index.clamp(0, _entries.length), entry);
    _commit();
  }

  void _commit() {
    notifyListeners();
    _store.save(_entries);
  }
}
