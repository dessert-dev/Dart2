import 'package:flutter/foundation.dart';

/// Selected bottom-navigation tab. Lives above MaterialApp, so a pushed
/// screen (the tour page) can also switch tabs.
class HomeTab extends ValueNotifier<int> {
  static const explore = 0;
  static const saved = 1;
  static const bookings = 2;
  static const diary = 3;
  static const profile = 4;

  HomeTab() : super(explore);
}
