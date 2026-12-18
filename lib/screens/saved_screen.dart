import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/wishlist_provider.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/swipe_delete_background.dart';
import '../widgets/tour_list_tile.dart';
import 'home_tab.dart';
import 'tour_detail_screen.dart';

/// Wishlist (HW9, the second provider). Swipe left removes, with UNDO.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistProvider>();
    final tours = wishlist.tours;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved tours')),
      body: tours.isEmpty
          ? EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'No saved tours yet',
              message:
                  'Tap the heart on any tour to keep it here.\n'
                  'Saved tours stay on the phone, even offline.',
              action: FilledButton.tonal(
                onPressed: () =>
                    context.read<HomeTab>().value = HomeTab.explore,
                child: const Text('Explore tours'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: tours.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final tour = tours[i];
                return Dismissible(
                  key: ValueKey('saved-${tour.id}'),
                  direction: DismissDirection.endToStart,
                  background: const SwipeDeleteBackground(label: 'Remove'),
                  onDismissed: (_) {
                    final provider = context.read<WishlistProvider>();
                    provider.toggle(tour);
                    showSnack(
                      context,
                      '${tour.title} removed',
                      onUndo: () => provider.restore(tour, i),
                    );
                  },
                  child: TourListTile(
                    tour: tour,
                    heroTag: 'saved-${tour.id}',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TourDetailScreen(
                          tour: tour,
                          heroTag: 'saved-${tour.id}',
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
