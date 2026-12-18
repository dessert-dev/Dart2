import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/diary_entry.dart';
import '../providers/diary_provider.dart';
import '../services/photo_service.dart';
import '../utils/format.dart';
import '../utils/snack.dart';
import '../widgets/diary_photo.dart';
import '../widgets/empty_state.dart';
import '../widgets/swipe_delete_background.dart';
import 'new_entry_screen.dart';
import 'photo_viewer_screen.dart';

/// LW13, Task 4: scrollable diary feed with caption, thumbnail and
/// coordinates.
class DiaryScreen extends StatelessWidget {
  const DiaryScreen({super.key});

  void _newEntry(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const NewEntryScreen()));

  /// Removes the entry with UNDO. The photo file is deleted only when the
  /// SnackBar closes without UNDO, so UNDO gets the photo back too.
  void _delete(BuildContext context, DiaryEntry entry, int index) {
    final provider = context.read<DiaryProvider>();
    provider.remove(entry.id);
    var undone = false;
    showSnack(
      context,
      'Diary entry deleted',
      onUndo: () {
        undone = true;
        provider.restore(entry, index);
      },
    ).closed.then((_) {
      if (!undone) PhotoService().delete(entry.photo);
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<DiaryProvider>().entries;
    return Scaffold(
      appBar: AppBar(title: const Text('Travel diary')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newEntry(context),
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('New entry'),
      ),
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.photo_camera_back_outlined,
              title: 'Your diary is empty',
              message:
                  'Take a photo on your trip. The app adds the GPS '
                  'point and keeps everything on the phone, even offline.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, i) {
                final entry = entries[i];
                return Dismissible(
                  key: ValueKey('diary-${entry.id}'),
                  direction: DismissDirection.endToStart,
                  background: const SwipeDeleteBackground(),
                  onDismissed: (_) => _delete(context, entry, i),
                  child: _DiaryCard(
                    entry: entry,
                    onDelete: () => _delete(context, entry, i),
                  ),
                );
              },
            ),
    );
  }
}

class _DiaryCard extends StatelessWidget {
  final DiaryEntry entry;
  final VoidCallback onDelete;

  const _DiaryCard({required this.entry, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    // Decode a copy about as wide as the card, not the full photo.
    final cacheWidth =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PhotoViewerScreen(entry: entry),
              ),
            ),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Hero(
                tag: 'diary-${entry.id}',
                child: DiaryPhoto(photo: entry.photo, cacheWidth: cacheWidth),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.caption,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            entry.hasLocation
                                ? Icons.place_rounded
                                : Icons.location_off_outlined,
                            size: 16,
                            color: entry.hasLocation ? scheme.primary : muted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              entry.coordinatesLabel +
                                  (entry.accuracy == null
                                      ? ''
                                      : '  ±${entry.accuracy!.round()} m'),
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 16, color: muted),
                          const SizedBox(width: 4),
                          Text(
                            formatDateTime(entry.createdAt),
                            style: TextStyle(fontSize: 13, color: muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete entry',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
