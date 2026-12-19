import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/cart/cart_bloc.dart';
import '../blocs/cart/cart_event.dart';
import '../models/booking_item.dart';
import '../models/tour.dart';
import '../providers/trips_provider.dart';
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

  /// The first date that still has free seats (or the first date at all).
  late DateTime _date = _dates.firstWhere(
    (d) => context.read<TripsProvider>().seatsLeft(tour, d) > 0,
    orElse: () => _dates.first,
  );
  int _travelers = 1;

  Tour get tour => widget.tour;

  void _pickDate(DateTime date) => setState(() => _date = date);

  void _addToBasket({required int travelers, required int freeSeats}) {
    // read, not watch: inside a callback we only send an event once.
    context.read<CartBloc>().add(
      AddTourEvent(tour, _date, travelers: travelers, limit: freeSeats),
    );
    setState(() => _travelers = 1);
    showSnack(
      context,
      'Added to basket: ${formatDay(_date)}, ${plural(travelers, 'traveler')}',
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
    // The free seats change when a trip is booked or cancelled.
    final trips = context.watch<TripsProvider>();
    // Read the date first: its first value needs context.read, which is
    // not allowed inside a select callback.
    final date = _date;
    final inBasket = context.select<CartBloc, int>(
      (b) => b.state.travelersFor(tour.id, date),
    );
    final freeSeats = trips.seatsLeft(tour, _date);
    final booked = trips.bookedSeats(tour.id, _date);
    // What can still go into the basket for this date (max 10 per line).
    final int canAdd = max(
      0,
      min(freeSeats, BookingItem.maxTravelers) - inBasket,
    );
    final int travelers = min(max(_travelers, 1), max(canAdd, 1));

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
                      final spots = trips.seatsLeft(tour, d);
                      final soldOut = spots == 0;
                      return ChoiceChip(
                        key: ValueKey('date-$i'),
                        selected: selected,
                        // A sold-out date can still be looked at (it says
                        // why), but nothing can be added for it.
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
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                decoration: soldOut
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: soldOut ? muted : null,
                              ),
                            ),
                            Text(
                              soldOut
                                  ? 'Sold out'
                                  : spots <= 4
                                  ? 'Only $spots left'
                                  : '$spots seats',
                              style: TextStyle(
                                fontSize: 11,
                                color: soldOut || spots > 4
                                    ? muted
                                    : const Color(0xFFE5484D),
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
                    Expanded(child: _PriceLine(tour: tour)),
                    TravelersStepper(
                      value: travelers,
                      max: max(canAdd, 1),
                      enabled: canAdd > 0,
                      onChanged: (v) => setState(() => _travelers = v),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SeatsNote(
                  freeSeats: freeSeats,
                  inBasket: inBasket,
                  canAdd: canAdd,
                  booked: booked,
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
                      // Nothing more can be added: show what is already in
                      // the basket (or the price per person when sold out).
                      canAdd > 0
                          ? 'Total for ${plural(travelers, 'traveler')}'
                          : inBasket > 0
                          ? 'In basket: ${plural(inBasket, 'traveler')}'
                          : 'Per person',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatTenge(
                          tour.price *
                              (canAdd > 0
                                  ? travelers
                                  : inBasket > 0
                                  ? inBasket
                                  : 1),
                        ),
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
                  key: const ValueKey('addToBasket'),
                  onPressed: canAdd == 0
                      ? null
                      : () => _addToBasket(
                          travelers: travelers,
                          freeSeats: freeSeats,
                        ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: Icon(
                    freeSeats == 0
                        ? Icons.block_rounded
                        : canAdd == 0
                        ? Icons.luggage_rounded
                        : Icons.add_rounded,
                  ),
                  label: Text(
                    freeSeats == 0
                        ? 'Sold out'
                        : canAdd == 0
                        ? 'In your basket'
                        : 'Add to basket',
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

/// "18 000 ₸ per person" with the old price crossed out on a sale.
class _PriceLine extends StatelessWidget {
  final Tour tour;
  const _PriceLine({required this.tour});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final old = tour.oldPrice;
    return Text.rich(
      TextSpan(
        children: [
          if (old != null && old > tour.price) ...[
            TextSpan(
              text: formatTenge(old),
              style: const TextStyle(decoration: TextDecoration.lineThrough),
            ),
            const TextSpan(text: '  '),
          ],
          TextSpan(
            text: formatTenge(tour.price),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const TextSpan(text: ' per person'),
        ],
      ),
      style: TextStyle(color: muted),
    );
  }
}

/// Explains the seats of the chosen date: free, already in the basket,
/// already booked by this user.
class _SeatsNote extends StatelessWidget {
  final int freeSeats;
  final int inBasket;
  final int canAdd;
  final int booked;

  const _SeatsNote({
    required this.freeSeats,
    required this.inBasket,
    required this.canAdd,
    required this.booked,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lines = <(IconData, String, Color)>[
      if (freeSeats == 0)
        (
          Icons.event_busy_rounded,
          'Sold out on this date. Pick another date.',
          scheme.error,
        )
      else if (canAdd == 0)
        (
          Icons.luggage_rounded,
          inBasket >= BookingItem.maxTravelers
              ? '${plural(inBasket, 'seat')} in your basket: the maximum '
                    'for one booking.'
              : 'All ${plural(freeSeats, 'free seat')} are in your basket.',
          scheme.primary,
        )
      else if (inBasket > 0)
        (
          Icons.luggage_outlined,
          '${plural(inBasket, 'seat')} already in your basket, '
              '$canAdd more can be added.',
          scheme.primary,
        ),
      if (booked > 0)
        (
          Icons.confirmation_number_outlined,
          'You booked ${plural(booked, 'seat')} on this date.',
          scheme.primary,
        ),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, text, color) in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(fontSize: 13, color: color, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
      ],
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
