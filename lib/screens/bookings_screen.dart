import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/cart/cart_bloc.dart';
import '../blocs/cart/cart_event.dart';
import '../blocs/cart/cart_state.dart';
import '../models/booking_item.dart';
import '../models/trip.dart';
import '../providers/trips_provider.dart';
import '../utils/confirm.dart';
import '../utils/format.dart';
import '../utils/snack.dart';
import '../widgets/empty_state.dart';
import '../widgets/swipe_delete_background.dart';
import '../widgets/tour_art.dart';
import '../widgets/travelers_stepper.dart';
import 'home_tab.dart';
import 'tour_detail_screen.dart';

/// Two tabs: the basket (CartBloc) and confirmed trips (TripsProvider).
class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The same number as the badges: seats in the basket.
    final seats = context.select<CartBloc, int>((b) => b.state.travelers);
    final trips = context.select<TripsProvider, int>((t) => t.count);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bookings'),
          bottom: TabBar(
            tabs: [
              Tab(text: seats == 0 ? 'Basket' : 'Basket ($seats)'),
              Tab(text: trips == 0 ? 'My trips' : 'My trips ($trips)'),
            ],
          ),
        ),
        body: const TabBarView(children: [_BasketTab(), _TripsTab()]),
      ),
    );
  }
}

// ------------------------------------------------------------------ basket

/// What is wrong with a basket line, or null when it can be booked.
String? _problem(BookingItem item, int freeSeats) {
  if (!item.isBookable()) {
    return 'This departure has passed. Remove it and pick another date.';
  }
  if (freeSeats == 0) return 'Sold out. Remove it and pick another date.';
  if (item.travelers > freeSeats) {
    return 'Only ${plural(freeSeats, 'seat')} left. Reduce the travelers.';
  }
  return null;
}

class _BasketTab extends StatelessWidget {
  const _BasketTab();

  Future<void> _clearAll(BuildContext context, CartState state) async {
    final ok = await confirm(
      context,
      title: 'Clear the basket?',
      message: 'All ${plural(state.items.length, 'tour')} will be removed.',
      confirmLabel: 'Clear',
    );
    if (!ok || !context.mounted) return;
    final bloc = context.read<CartBloc>();
    final backup = state.items;
    bloc.add(const ClearCartEvent());
    showSnack(
      context,
      'Basket cleared',
      onUndo: () => bloc.add(RestoreCartEvent(backup)),
    );
  }

  Future<void> _checkout(BuildContext context, CartState state) async {
    final ok = await confirm(
      context,
      title: 'Confirm booking',
      message:
          '${plural(state.items.length, 'tour')}, '
          '${plural(state.travelers, 'traveler')}.\n'
          'Total to pay: ${formatTenge(state.total)}.\n\n'
          'This is a demo: no money is charged.',
      confirmLabel: 'Book now',
      destructive: false,
    );
    if (!ok || !context.mounted) return;
    final trip = context.read<TripsProvider>().book(
      state.items,
      paid: state.total,
    );
    if (trip == null) {
      // The seats changed while the dialog was open.
      showSnack(
        context,
        'Some seats are no longer free. Check the basket.',
        error: true,
      );
      return;
    }
    context.read<CartBloc>().add(const ClearCartEvent());
    DefaultTabController.of(context).animateTo(1);
    showSnack(context, 'Booked! Your code is ${trip.code}');
  }

  @override
  Widget build(BuildContext context) {
    // watch: a booked or cancelled trip changes the free seats.
    final trips = context.watch<TripsProvider>();
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        if (state.isEmpty) {
          return EmptyState(
            icon: Icons.luggage_outlined,
            title: 'Your basket is empty',
            message: 'Pick a tour, choose a date and the number of travelers.',
            action: FilledButton.tonal(
              onPressed: () => context.read<HomeTab>().value = HomeTab.explore,
              child: const Text('Explore tours'),
            ),
          );
        }
        final items = state.items;
        final free = [for (final i in items) trips.seatsLeft(i.tour, i.date)];
        final problems = [
          for (var n = 0; n < items.length; n++) _problem(items[n], free[n]),
        ];
        final blocked = problems.any((p) => p != null);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Swipe left to remove',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _clearAll(context, state),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE5484D),
                    ),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                    label: const Text('Clear all'),
                  ),
                ],
              ),
            ),
            Expanded(
              // LW8: ListView.separated + Dismissible + SnackBar with UNDO.
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  if (i == items.length) return _Summary(state: state);
                  final item = items[i];
                  return Dismissible(
                    key: ValueKey(item.key),
                    direction: DismissDirection.endToStart,
                    background: const SwipeDeleteBackground(label: 'Remove'),
                    onDismissed: (_) {
                      final bloc = context.read<CartBloc>();
                      bloc.add(RemoveBookingEvent(item.key));
                      showSnack(
                        context,
                        '${item.tour.title} removed',
                        onUndo: () => bloc.add(RestoreBookingEvent(item, i)),
                      );
                    },
                    child: _BookingTile(
                      item: item,
                      freeSeats: free[i],
                      problem: problems[i],
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('checkout'),
                    onPressed: blocked ? null : () => _checkout(context, state),
                    icon: Icon(
                      blocked
                          ? Icons.error_outline_rounded
                          : Icons.verified_rounded,
                    ),
                    label: Text(
                      blocked
                          ? 'Fix the marked tours to book'
                          : 'Book for ${formatTenge(state.total)}',
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BookingTile extends StatelessWidget {
  final BookingItem item;
  final int freeSeats;
  final String? problem;

  const _BookingTile({
    required this.item,
    required this.freeSeats,
    required this.problem,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final error = problem != null;
    final max = min(freeSeats, BookingItem.maxTravelers);
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: error
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: scheme.error, width: 1.5),
            )
          : null,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TourDetailScreen(
              tour: item.tour,
              heroTag: 'basket-${item.key}',
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: TourArt(tour: item.tour, borderRadius: 12),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.tour.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatDay(item.date)} · ${relativeDays(item.date)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TravelersStepper(
                              compact: true,
                              value: item.travelers,
                              // Over the limit only "minus" works.
                              max: max < 1 ? 1 : max,
                              enabled: item.isBookable(),
                              onChanged: (v) => context.read<CartBloc>().add(
                                ChangeTravelersEvent(
                                  item.key,
                                  v - item.travelers,
                                  limit: max,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  formatTenge(item.total),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (error) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: scheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        problem!,
                        style: TextStyle(fontSize: 13, color: scheme.error),
                      ),
                    ),
                  ],
                ),
              ] else if (item.travelers >= max &&
                  max < BookingItem.maxTravelers)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    freeSeats == 1
                        ? 'You are taking the last free seat on this date.'
                        : 'You are taking all ${plural(freeSeats, 'free seat')}'
                              ' on this date.',
                    style: TextStyle(fontSize: 12.5, color: muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final CartState state;
  const _Summary({required this.state});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget row(String label, String value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: bold ? null : muted),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: bold ? 17 : 14,
            ),
          ),
        ],
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            row('Travelers', '${state.travelers}'),
            row('Tours', formatTenge(state.subtotal)),
            row('Service fee (5%)', formatTenge(state.fee)),
            const Divider(height: 18),
            row('Total', formatTenge(state.total), bold: true),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------- trips

class _TripsTab extends StatelessWidget {
  const _TripsTab();

  /// Upcoming trip: cancelling frees its seats. Completed trip: only the
  /// history line goes. Both with UNDO.
  void _remove(BuildContext context, Trip trip, int index, TripStatus status) {
    final provider = context.read<TripsProvider>();
    provider.cancel(trip);
    final cancelled = status == TripStatus.upcoming;
    showSnack(
      context,
      cancelled
          ? 'Trip ${trip.code} cancelled, '
                '${plural(trip.travelers, 'seat')} free again'
          : '${trip.code} removed from history',
      onUndo: () {
        if (!provider.restore(trip, index)) {
          showSnack(
            context,
            'Cannot undo: those seats were booked again.',
            error: true,
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final trips = context.watch<TripsProvider>().trips;
    if (trips.isEmpty) {
      return const EmptyState(
        icon: Icons.confirmation_number_outlined,
        title: 'No trips booked yet',
        message: 'Confirmed bookings appear here with their booking code.',
      );
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: trips.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Text(
            'Swipe left to cancel an upcoming trip: its seats become free '
            'again.',
            style: TextStyle(color: muted, fontSize: 13),
          );
        }
        final trip = trips[i - 1];
        final status = trip.status();
        return Dismissible(
          key: ValueKey('trip-${trip.code}'),
          // A trip that has started can't be cancelled any more.
          direction: status == TripStatus.inProgress
              ? DismissDirection.none
              : DismissDirection.endToStart,
          background: SwipeDeleteBackground(
            label: status == TripStatus.upcoming ? 'Cancel' : 'Delete',
          ),
          confirmDismiss: (_) => status == TripStatus.upcoming
              ? confirm(
                  context,
                  title: 'Cancel ${trip.code}?',
                  message:
                      'Its ${plural(trip.travelers, 'seat')} will be free '
                      'again for other travelers.',
                  confirmLabel: 'Cancel trip',
                  cancelLabel: 'Keep',
                )
              : confirm(
                  context,
                  title: 'Remove ${trip.code}?',
                  message: 'The completed trip will be removed from history.',
                  confirmLabel: 'Remove',
                ),
          onDismissed: (_) => _remove(context, trip, i - 1, status),
          child: _TripCard(trip: trip, status: status),
        );
      },
    );
  }
}

class _TripCard extends StatelessWidget {
  final Trip trip;
  final TripStatus status;
  const _TripCard({required this.trip, required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final (label, color) = switch (status) {
      TripStatus.upcoming => (
        'Starts ${relativeDays(trip.firstDeparture)}',
        scheme.primaryContainer,
      ),
      TripStatus.inProgress => ('On the way', scheme.tertiaryContainer),
      TripStatus.completed => ('Completed', scheme.surfaceContainerHighest),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.confirmation_number_rounded, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  trip.code,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Booked ${formatDateTime(trip.bookedAt)}',
              style: TextStyle(fontSize: 12, color: muted),
            ),
            const Divider(height: 22),
            for (final item in trip.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: TourArt(tour: item.tour, borderRadius: 8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.tour.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${formatDay(item.date)} · ${item.tour.durationLabel}'
                            ' · ${plural(item.travelers, 'traveler')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Text('Paid (demo)', style: TextStyle(color: muted)),
                const Spacer(),
                Text(
                  formatTenge(trip.paid),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
