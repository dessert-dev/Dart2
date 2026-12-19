import 'package:material_ui/material_ui.dart';

import '../models/tour.dart';
import '../utils/format.dart';
import 'rating.dart';
import 'tour_art.dart';
import 'wishlist_button.dart';

/// HW8, Tab 1: thumbnail, title, rating and price.
class TourListTile extends StatelessWidget {
  final Tour tour;
  final VoidCallback onTap;

  /// Must be unique on the screen: the same tour is in Explore and Saved.
  final String heroTag;

  const TourListTile({
    super.key,
    required this.tour,
    required this.onTap,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Hero(
                tag: heroTag,
                child: SizedBox(
                  width: 92,
                  height: 92,
                  child: TourArt(tour: tour, borderRadius: 14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tour.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${tour.region} · ${tour.durationLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        // scaleDown: on a narrow phone the rating shrinks
                        // a little instead of overflowing.
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Rating(
                                value: tour.rating,
                                reviews: tour.reviews,
                                size: 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // On sale: the old price crossed out above.
                            if (tour.oldPrice != null &&
                                tour.oldPrice! > tour.price)
                              Text(
                                formatTenge(tour.oldPrice!),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: muted,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            Text(
                              formatTenge(tour.price),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              WishlistButton(tour: tour),
            ],
          ),
        ),
      ),
    );
  }
}
