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

/// Two tabs: the basket (CartBloc) and confirmed trips (TripsProvider).
class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final seats = context.select<CartBloc, int>((b) => b.state.items.length);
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
    final trip = context.read<TripsProvider>().book(state.items);
    context.read<CartBloc>().add(const ClearCartEvent());
    DefaultTabController.of(context).animateTo(1);
    showSnack(context, 'Booked! Your code is ${trip.code}');
  }

  @override
  Widget build(BuildContext context) {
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
                    background: const SwipeDeleteBackground(),
                    onDismissed: (_) {
                      final bloc = context.read<CartBloc>();
                      bloc.add(RemoveBookingEvent(item.key));
                      showSnack(
                        context,
                        '${item.tour.title} removed',
                        onUndo: () => bloc.add(RestoreBookingEvent(item, i)),
                      );
                    },
                    child: _BookingTile(item: item),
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
                    onPressed: () => _checkout(context, state),
                    icon: const Icon(Icons.verified_rounded),
                    label: Text('Book for ${formatTenge(state.total)}'),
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
  const _BookingTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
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
                    style: TextStyle(fontSize: 12.5, color: muted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TravelersStepper(
                        compact: true,
                        value: item.travelers,
                        onChanged: (v) => context.read<CartBloc>().add(
                          ChangeTravelersEvent(item.key, v - item.travelers),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatTenge(item.total),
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
          ],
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
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: trips.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final trip = trips[i];
        return Dismissible(
          key: ValueKey('trip-${trip.code}'),
          direction: DismissDirection.endToStart,
          background: const SwipeDeleteBackground(label: 'Cancel'),
          confirmDismiss: (_) => confirm(
            context,
            title: 'Cancel ${trip.code}?',
            message: 'The booking will be removed from your trips.',
            confirmLabel: 'Cancel trip',
          ),
          onDismissed: (_) {
            final provider = context.read<TripsProvider>();
            provider.cancel(trip);
            showSnack(
              context,
              'Trip ${trip.code} cancelled',
              onUndo: () => provider.restore(trip, i),
            );
          },
          child: _TripCard(trip: trip),
        );
      },
    );
  }
}

class _TripCard extends StatelessWidget {
  final Trip trip;
  const _TripCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final upcoming = !trip.firstDeparture.isBefore(DateTime.now());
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: upcoming
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    upcoming
                        ? 'Starts ${relativeDays(trip.firstDeparture)}'
                        : 'Completed',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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
                            '${formatDay(item.date)} · ${plural(item.travelers, 'traveler')}',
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
                  formatTenge(
                    trip.total +
                        (trip.total * CartState.feeRate).roundToDouble(),
                  ),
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
