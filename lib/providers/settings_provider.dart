import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/storage_keys.dart';

/// LW11, Features 1 and 2: dark mode and the user name. Both are read in
/// the constructor from prefs that main() already loaded, so the very first
/// frame has the right theme and greeting.
class SettingsProvider extends ChangeNotifier {
  final SharedPreferences _prefs;

  SettingsProvider(this._prefs)
    : _isDarkMode = _prefs.getBool(StorageKeys.darkMode) ?? false,
      _userName = _prefs.getString(StorageKeys.userName) ?? '';

  bool _isDarkMode;
  String _userName;

  bool get isDarkMode => _isDarkMode;
  String get userName => _userName;

  Future<void> setDarkMode(bool value) async {
    if (value == _isDarkMode) return;
    _isDarkMode = value;
    notifyListeners();
    await _prefs.setBool(StorageKeys.darkMode, value);
  }

  Future<void> setUserName(String name) async {
    final clean = name.trim();
    if (clean == _userName) return;
    _userName = clean;
    notifyListeners();
    if (clean.isEmpty) {
      await _prefs.remove(StorageKeys.userName);
    } else {
      await _prefs.setString(StorageKeys.userName, clean);
    }
  }
}
