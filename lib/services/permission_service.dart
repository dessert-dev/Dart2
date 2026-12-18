import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Result of asking for a runtime permission.
enum PermissionResult {
  granted,

  /// Denied this time: the app may ask again later.
  denied,

  /// "Don't ask again" (Android) or denied once on iOS: the system dialog
  /// will never show again, only the Settings app can change it.
  permanentlyDenied,
}

/// LW13, Task 1: runtime checks for the camera.
/// (Location permission is checked by [LocationService] via geolocator.)
class PermissionService {
  const PermissionService();

  Future<PermissionResult> requestCamera() async {
    // A browser asks for the camera itself when the picker opens.
    if (kIsWeb) return PermissionResult.granted;
    var status = await Permission.camera.status;
    if (status.isGranted || status.isLimited) return PermissionResult.granted;
    if (status.isPermanentlyDenied) return PermissionResult.permanentlyDenied;
    status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) return PermissionResult.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return PermissionResult.permanentlyDenied;
    }
    return PermissionResult.denied;
  }

  /// Opens this app's page in the system Settings.
  Future<bool> openSettings() => openAppSettings();
}
