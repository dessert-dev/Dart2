import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/packing_item.dart';
import '../services/storage_keys.dart';
import 'json_list_store.dart';

/// LW11, Feature 3: create, complete and delete items, persisted as JSON.
class PackingProvider extends ChangeNotifier {
  final JsonListStore<PackingItem> _store;

  PackingProvider(SharedPreferences prefs)
    : _store = JsonListStore(
        prefs: prefs,
        key: StorageKeys.packing,
        fromJson: PackingItem.fromJson,
        toJson: (i) => i.toJson(),
      ) {
    _items = _store.load();
  }

  List<PackingItem> _items = [];

  /// Newest first. Ticking an item does not move it: a row that jumps
  /// away under the finger makes the next tap hit a different item.
  List<PackingItem> get items => List.unmodifiable(_items);

  int get total => _items.length;
  int get packedCount => _items.where((i) => i.packed).length;

  void add(String title) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final now = DateTime.now();
    _items = [
      PackingItem(
        id: now.microsecondsSinceEpoch.toString(),
        title: clean,
        createdAt: now,
      ),
      ..._items,
    ];
    _commit();
  }

  void toggle(String id) {
    _items = [
      for (final i in _items) i.id == id ? i.copyWith(packed: !i.packed) : i,
    ];
    _commit();
  }

  void remove(String id) {
    _items = _items.where((i) => i.id != id).toList();
    _commit();
  }

  void restore(PackingItem item) {
    if (_items.any((i) => i.id == item.id)) return;
    // Back to its place by creation time (the list is newest first).
    final index = _items.indexWhere(
      (i) => i.createdAt.isBefore(item.createdAt),
    );
    _items = [..._items]..insert(index == -1 ? _items.length : index, item);
    _commit();
  }

  void clear() {
    _items = [];
    _commit();
  }

  void restoreAll(List<PackingItem> items) {
    _items = List.of(items);
    _commit();
  }

  /// A ready list for the first visit.
  void addEssentials() {
    for (final title in const [
      'Passport / ID card',
      'Power bank',
      'Water bottle',
      'Sunscreen',
      'Warm jacket',
      'Trekking shoes',
    ]) {
      if (!_items.any((i) => i.title == title)) add(title);
    }
  }

  void _commit() {
    notifyListeners();
    _store.save(_items);
  }
}
