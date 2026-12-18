import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Shows a diary photo: a `data:` URL (browser) or a file (phone).
/// [cacheWidth] decodes a small copy for thumbnails instead of the full
/// photo, which keeps the feed light on memory.
class DiaryPhoto extends StatelessWidget {
  final String photo;
  final BoxFit fit;
  final int? cacheWidth;

  const DiaryPhoto({
    super.key,
    required this.photo,
    this.fit = BoxFit.cover,
    this.cacheWidth,
  });

  @override
  Widget build(BuildContext context) {
    Widget broken(BuildContext context, Object error, StackTrace? stack) =>
        Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image_outlined, size: 32),
        );

    if (photo.startsWith('data:')) {
      final comma = photo.indexOf(',');
      return Image.memory(
        base64Decode(photo.substring(comma + 1)),
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: broken,
      );
    }
    if (photo.startsWith('blob:') || photo.startsWith('http')) {
      return Image.network(
        photo,
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: broken,
      );
    }
    return Image.file(
      File(photo),
      fit: fit,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: broken,
    );
  }
}
