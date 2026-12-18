import 'package:material_ui/material_ui.dart';

import '../models/tour.dart';
import '../utils/format.dart';
import 'rating.dart';
import 'tour_art.dart';
import 'tour_badge.dart';
import 'wishlist_button.dart';

/// HW8, Tab 2: e-commerce style card with a badge.
class TourGridCard extends StatelessWidget {
  final Tour tour;
  final VoidCallback onTap;
  final String heroTag;

  const TourGridCard({
    super.key,
    required this.tour,
    required this.onTap,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: heroTag,
                    child: TourArt(tour: tour),
                  ),
                  if (tour.badge != null)
                    Positioned(top: 8, left: 8, child: TourBadge(tour.badge!)),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: WishlistButton(tour: tour, onImage: true, size: 18),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        tour.durationLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tour.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Rating(value: tour.rating, reviews: tour.reviews, size: 12),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          formatTenge(tour.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      if (tour.oldPrice != null) ...[
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            formatTenge(tour.oldPrice!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
