import 'package:material_ui/material_ui.dart';

import '../models/diary_entry.dart';
import '../utils/format.dart';
import '../widgets/diary_photo.dart';

/// Full-screen photo with pinch zoom.
class PhotoViewerScreen extends StatelessWidget {
  final DiaryEntry entry;
  const PhotoViewerScreen({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          entry.caption,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Hero(
                  tag: 'diary-${entry.id}',
                  child: DiaryPhoto(photo: entry.photo, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.place_rounded,
                    color: Colors.white70,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      entry.coordinatesLabel,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  Text(
                    formatDateTime(entry.createdAt),
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
