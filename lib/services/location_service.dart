import 'package:geolocator/geolocator.dart';

/// Why there is no location.
class LocationFailure implements Exception {
  final String message;

  /// True when only the Settings app can fix it ("Don't ask again",
  /// location services switched off).
  final bool needsSettings;
  final bool serviceOff;

  const LocationFailure(
    this.message, {
    this.needsSettings = false,
    this.serviceOff = false,
  });

  @override
  String toString() => message;
}

/// LW13, Task 3: one GPS fix with LocationAccuracy.high.
class LocationService {
  const LocationService();

  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationFailure(
        'Location is switched off on this device.',
        needsSettings: true,
        serviceOff: true,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationFailure('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(
        'Location is blocked for Steppe Trails. Allow it in Settings.',
        needsSettings: true,
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  Future<bool> openSettings({bool locationServices = false}) => locationServices
      ? Geolocator.openLocationSettings()
      : Geolocator.openAppSettings();
}
