import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/tour.dart';
import '../services/storage_keys.dart';
import 'json_list_store.dart';

/// LW9 homework: the second provider (the lab's FavoritesProvider).
/// Whole tours are saved, so the Saved tab works even without internet.
class WishlistProvider extends ChangeNotifier {
  final JsonListStore<Tour> _store;

  WishlistProvider(SharedPreferences prefs)
    : _store = JsonListStore(
        prefs: prefs,
        key: StorageKeys.wishlist,
        fromJson: Tour.fromJson,
        toJson: (t) => t.toJson(),
      ) {
    _tours = _store.load();
  }

  List<Tour> _tours = [];

  List<Tour> get tours => List.unmodifiable(_tours);
  int get count => _tours.length;

  bool contains(Tour tour) => _tours.any((t) => t.id == tour.id);

  /// Returns true when the tour is now saved.
  bool toggle(Tour tour) {
    final saved = !contains(tour);
    _tours = saved
        ? [tour, ..._tours]
        : _tours.where((t) => t.id != tour.id).toList();
    _commit();
    return saved;
  }

  /// UNDO after removing from the Saved tab.
  void restore(Tour tour, int index) {
    if (contains(tour)) return;
    _tours = [..._tours]..insert(index.clamp(0, _tours.length), tour);
    _commit();
  }

  void _commit() {
    notifyListeners();
    _store.save(_tours);
  }
}
