import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/cart/cart_bloc.dart';
import '../blocs/cart/cart_event.dart';
import '../models/booking_item.dart';
import '../models/tour.dart';
import '../services/weather_service.dart';
import '../utils/format.dart';
import '../utils/snack.dart';
import '../widgets/count_badge.dart';
import '../widgets/rating.dart';
import '../widgets/section_title.dart';
import '../widgets/tour_art.dart';
import '../widgets/tour_badge.dart';
import '../widgets/travelers_stepper.dart';
import '../widgets/weather_card.dart';
import '../widgets/wishlist_button.dart';
import 'home_tab.dart';

/// HW10: the detail screen with the full description and price, plus the
/// live weather at the meeting point and the booking form (date +
/// travelers).
class TourDetailScreen extends StatefulWidget {
  final Tour tour;
  final String heroTag;

  const TourDetailScreen({
    super.key,
    required this.tour,
    required this.heroTag,
  });

  @override
  State<TourDetailScreen> createState() => _TourDetailScreenState();
}

class _TourDetailScreenState extends State<TourDetailScreen> {
  late final List<DateTime> _dates = widget.tour.upcomingDates();
  late DateTime _date = _dates.first;
  int _travelers = 1;

  Tour get tour => widget.tour;

  int get _maxTravelers =>
      tour.spotsLeft(_date).clamp(1, BookingItem.maxTravelers);

  void _pickDate(DateTime date) {
    setState(() {
      _date = date;
      _travelers = _travelers.clamp(1, _maxTravelers);
    });
  }

  void _addToBookings() {
    // read, not watch: inside a callback we only send an event once.
    context.read<CartBloc>().add(
      AddTourEvent(tour, _date, travelers: _travelers),
    );
    showSnack(
      context,
      'Added: ${formatDay(_date)}, ${plural(_travelers, 'traveler')}',
      actionLabel: 'VIEW',
      onAction: () {
        context.read<HomeTab>().value = HomeTab.bookings;
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    // watch: the badge must rebuild when the basket changes.
    final seats = context.select<CartBloc, int>((b) => b.state.travelers);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            backgroundColor: scheme.surface,
            leading: Padding(
              padding: const EdgeInsets.all(6),
              child: CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.92),
                child: const BackButton(color: Colors.black87),
              ),
            ),
            actions: [
              WishlistButton(tour: tour, onImage: true),
              const SizedBox(width: 8),
              Material(
                color: Colors.white.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Bookings',
                  onPressed: () {
                    context.read<HomeTab>().value = HomeTab.bookings;
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  icon: CountBadge(
                    count: seats,
                    child: const Icon(
                      Icons.luggage_outlined,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: widget.heroTag,
                child: TourArt(tour: tour),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            sliver: SliverList.list(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        tour.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                    ),
                    if (tour.badge != null) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: TourBadge(tour.badge!),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.place_outlined, size: 16, color: muted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(tour.region, style: TextStyle(color: muted)),
                    ),
                    Rating(value: tour.rating, reviews: tour.reviews),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Fact(Icons.landscape_outlined, tour.category.label),
                    _Fact(Icons.schedule_rounded, tour.durationLabel),
                    _Fact(Icons.hiking_rounded, tour.difficulty),
                    _Fact(Icons.groups_outlined, 'Up to ${tour.groupSize}'),
                  ],
                ),
                const SectionTitle('Weather at the meeting point'),
                WeatherCard(
                  lat: tour.lat,
                  lon: tour.lon,
                  service: context.read<WeatherService>(),
                ),
                const SectionTitle('About the tour'),
                Text(
                  tour.description,
                  style: const TextStyle(height: 1.45, fontSize: 15),
                ),
                if (tour.highlights.isNotEmpty) ...[
                  const SectionTitle('Highlights'),
                  for (final h in tour.highlights)
                    _Bullet(
                      icon: Icons.auto_awesome_rounded,
                      text: h,
                      color: scheme.tertiary,
                    ),
                ],
                if (tour.includes.isNotEmpty) ...[
                  const SectionTitle('Included'),
                  for (final i in tour.includes)
                    _Bullet(
                      icon: Icons.check_circle_rounded,
                      text: i,
                      color: scheme.primary,
                    ),
                ],
                const SectionTitle('Choose a date'),
                SizedBox(
                  height: 66,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _dates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final d = _dates[i];
                      final selected = d == _date;
                      final spots = tour.spotsLeft(d);
                      return ChoiceChip(
                        selected: selected,
                        onSelected: (_) => _pickDate(d),
                        showCheckmark: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        label: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatDay(d),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              spots <= 4 ? 'Only $spots left' : '$spots spots',
                              style: TextStyle(
                                fontSize: 11,
                                color: spots <= 4
                                    ? const Color(0xFFE5484D)
                                    : muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SectionTitle('Travelers'),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${formatTenge(tour.price)} per person',
                        style: TextStyle(color: muted),
                      ),
                    ),
                    TravelersStepper(
                      value: _travelers,
                      max: _maxTravelers,
                      onChanged: (v) => setState(() => _travelers = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              // 2 : 3 split, so neither the price nor the button can push
              // the other off a narrow (360 dp) screen.
              Flexible(
                flex: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total for ${plural(_travelers, 'traveler')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatTenge(tour.price * _travelers),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: _addToBookings,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Add to basket',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Fact(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _Bullet({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.3))),
        ],
      ),
    );
  }
}
