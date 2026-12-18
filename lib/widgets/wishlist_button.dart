import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/tour.dart';
import '../providers/wishlist_provider.dart';
import '../utils/snack.dart';

/// Heart that saves a tour to the wishlist. [onImage] draws it in a white
/// circle so it is visible on top of a picture.
class WishlistButton extends StatelessWidget {
  final Tour tour;
  final bool onImage;
  final double size;

  const WishlistButton({
    super.key,
    required this.tour,
    this.onImage = false,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    // select: rebuild only when THIS tour's saved state changes.
    final saved = context.select<WishlistProvider, bool>(
      (w) => w.contains(tour),
    );
    final icon = Icon(
      saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      color: saved
          ? const Color(0xFFE5484D)
          : (onImage ? Colors.black87 : null),
      size: size,
    );
    void toggle() {
      final nowSaved = context.read<WishlistProvider>().toggle(tour);
      showSnack(
        context,
        nowSaved ? 'Saved to your wishlist' : 'Removed from wishlist',
      );
    }

    final tooltip = saved ? 'Remove from wishlist' : 'Save to wishlist';
    if (!onImage) {
      return IconButton(onPressed: toggle, icon: icon, tooltip: tooltip);
    }
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: toggle,
        child: Tooltip(
          message: tooltip,
          child: Padding(padding: const EdgeInsets.all(7), child: icon),
        ),
      ),
    );
  }
}
