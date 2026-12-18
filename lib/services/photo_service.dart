import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// LW13, Task 2: camera and gallery with compression.
///
/// A phone photo is 4000x3000 px and 3-8 MB. Decoded for `Image.file` it
/// takes 4000 x 3000 x 4 bytes = 48 MB of memory, so a feed of such photos
/// stutters and can crash. `imageQuality: 80` plus `maxWidth: 1600` gives
/// a 200-400 KB file that still looks sharp on a phone screen.
class PhotoService {
  static const int quality = 80;
  static const double maxSide = 1600;

  final ImagePicker _picker;
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Returns null when the user closes the camera or gallery.
  Future<XFile?> pick(ImageSource source) => _picker.pickImage(
    source: source,
    imageQuality: quality,
    maxWidth: maxSide,
    maxHeight: maxSide,
    preferredCameraDevice: CameraDevice.rear,
  );

  /// Moves the picked photo where it will survive: the picker's file is in
  /// a cache folder the system may clean. On the web there are no files, so
  /// the compressed bytes are kept as a `data:` URL.
  Future<String> persist(XFile file, String id) async {
    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/diary');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    final target = '${folder.path}/$id.jpg';
    await File(file.path).copy(target);
    return target;
  }

  /// Deletes the photo file of a removed diary entry.
  Future<void> delete(String photo) async {
    if (kIsWeb || photo.startsWith('data:')) return;
    try {
      final file = File(photo);
      if (file.existsSync()) await file.delete();
    } catch (_) {
      // Already gone: nothing to do.
    }
  }
}
