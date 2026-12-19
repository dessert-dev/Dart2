import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steppe_trails/blocs/auth/auth_cubit.dart';
import 'package:steppe_trails/blocs/auth/auth_state.dart';
import 'package:steppe_trails/models/booking_item.dart';
import 'package:steppe_trails/providers/packing_provider.dart';
import 'package:steppe_trails/providers/settings_provider.dart';
import 'package:steppe_trails/providers/trips_provider.dart';
import 'package:steppe_trails/providers/wishlist_provider.dart';
import 'package:steppe_trails/services/secure_vault.dart';

import 'helpers.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('LW11: dark mode and name survive a restart', () async {
    final settings = SettingsProvider(prefs);
    await settings.setDarkMode(true);
    await settings.setUserName('  Dana ');
    final restarted = SettingsProvider(prefs);
    expect(restarted.isDarkMode, isTrue);
    expect(restarted.userName, 'Dana');
  });

  test('packing list: no duplicates, unique ids for "Add essentials"', () {
    final packing = PackingProvider(prefs);
    expect(packing.add('Water bottle'), isTrue);
    expect(packing.add('  water   BOTTLE '), isFalse);
    expect(packing.add('   '), isFalse);
    packing.addEssentials(); // also has "Water bottle"
    expect(packing.total, 6);
    final ids = packing.items.map((i) => i.id).toSet();
    expect(ids, hasLength(6));
    // Ticking one item ticks only that item.
    packing.toggle(packing.items.first.id);
    expect(packing.packedCount, 1);
  });

  test('LW11: packing items are created, ticked, deleted and saved', () {
    final packing = PackingProvider(prefs);
    packing.add('Power bank');
    packing.add('Sunscreen');
    final id = packing.items.firstWhere((i) => i.title == 'Power bank').id;
    packing.toggle(id);
    expect(packing.packedCount, 1);
    // Ticking does not reorder; the newest item stays on top.
    expect(packing.items.first.title, 'Sunscreen');

    final restarted = PackingProvider(prefs);
    expect(restarted.total, 2);
    expect(restarted.packedCount, 1);

    final removed = restarted.items.first;
    restarted.remove(removed.id);
    expect(restarted.total, 1);
    restarted.restore(removed);
    expect(restarted.total, 2);
  });

  test('wishlist toggles, restores and persists whole tours', () {
    final wishlist = WishlistProvider(prefs);
    expect(wishlist.toggle(tour(1)), isTrue);
    expect(wishlist.toggle(tour(2)), isTrue);
    expect(wishlist.toggle(tour(1)), isFalse);
    wishlist.restore(tour(1), 1);
    final restarted = WishlistProvider(prefs);
    expect(restarted.tours.map((t) => t.id), [2, 1]);
    expect(restarted.tours.first.title, 'Tour 2');
  });

  test('booking a basket creates a trip with a code', () {
    final trips = TripsProvider(prefs);
    final trip = trips.book([
      BookingItem(tour: tour(1), date: DateTime(2027, 1, 9), travelers: 2),
    ], paid: 21000)!;
    expect(trip.code, matches(RegExp(r'^ST-\d{4}$')));
    expect(TripsProvider(prefs).trips.single.total, 20000);
    expect(TripsProvider(prefs).trips.single.paid, 21000);
  });

  group('seats', () {
    final date = DateTime(2027, 1, 9);
    final t = tour(1);

    test('booking takes seats, cancelling gives them back', () {
      final trips = TripsProvider(prefs);
      final free = t.baseSpots(date);
      expect(trips.seatsLeft(t, date), free);

      // Take the last 2 seats.
      final before = trips.book([
        BookingItem(tour: t, date: date, travelers: free - 2),
      ], paid: 0)!;
      expect(trips.seatsLeft(t, date), 2);
      final last = trips.book([
        BookingItem(tour: t, date: date, travelers: 2),
      ], paid: 0)!;
      expect(trips.seatsLeft(t, date), 0); // sold out
      expect(trips.bookedSeats(t.id, date), free);

      trips.cancel(last);
      expect(trips.seatsLeft(t, date), 2); // back again
      trips.cancel(before);
      expect(trips.seatsLeft(t, date), free);
      // Saved: a restart sees the same seats.
      expect(TripsProvider(prefs).seatsLeft(t, date), free);
    });

    test('a departure is never overbooked', () {
      final trips = TripsProvider(prefs);
      final free = t.baseSpots(date);
      final tooMany = BookingItem(tour: t, date: date, travelers: free + 1);
      expect(trips.fits([tooMany]), isFalse);
      expect(trips.book([tooMany], paid: 0), isNull);
      expect(trips.count, 0);
    });

    test('UNDO of a cancel is refused when the seats were taken again', () {
      final trips = TripsProvider(prefs);
      final free = t.baseSpots(date);
      final first = trips.book([
        BookingItem(tour: t, date: date, travelers: free),
      ], paid: 0)!;
      trips.cancel(first);
      trips.book([BookingItem(tour: t, date: date, travelers: 1)], paid: 0);
      expect(trips.restore(first, 0), isFalse);
      expect(trips.count, 1);
    });

    test('trip codes are unique', () {
      // A "random" that repeats 1234, 1234, 5678.
      final trips = TripsProvider(prefs, random: _Repeat([234, 234, 4678]));
      final a = trips.book([BookingItem(tour: t, date: date)], paid: 0)!;
      final b = trips.book([BookingItem(tour: t, date: date)], paid: 0)!;
      expect(a.code, 'ST-1234');
      expect(b.code, 'ST-5678');
    });
  });

  group('LW12: AuthCubit', () {
    test('wrong password: Loading -> Error, nothing saved', () async {
      final store = MemorySecureStore();
      final cubit = AuthCubit(SecureVault(store), delay: Duration.zero);
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);
      await cubit.login(AuthCubit.demoEmail, 'nope123');
      await Future<void>.delayed(Duration.zero);
      expect(states, [isA<AuthLoading>(), isA<AuthError>()]);
      expect(store.values, isEmpty);
      await sub.cancel();
      await cubit.close();
    });

    test(
      'demo account: Success, token in the vault, logout clears it',
      () async {
        final store = MemorySecureStore();
        final vault = SecureVault(store);
        final cubit = AuthCubit(vault, delay: Duration.zero);
        await cubit.login(' Traveler@Narxoz.kz ', AuthCubit.demoPassword);
        expect(cubit.state, const AuthSuccess(AuthCubit.demoEmail));
        final session = await vault.readSession();
        expect(session?.email, AuthCubit.demoEmail);
        expect(session!.token, hasLength(32));
        expect(store.values.values, isNot(contains(AuthCubit.demoPassword)));

        await cubit.logout();
        expect(cubit.state, const AuthInitial());
        expect(await vault.readSession(), isNull);
        await cubit.close();
      },
    );

    test('the same error twice is still two states (SnackBar shows again)', () {
      expect(const AuthError('x', 1) == const AuthError('x', 2), isFalse);
    });

    test('a saved session starts in AuthSuccess', () {
      final cubit = AuthCubit(
        SecureVault(MemorySecureStore()),
        savedSession: const Session(email: 'a@b.kz', token: 't'),
      );
      expect(cubit.state, const AuthSuccess('a@b.kz'));
    });
  });

  test('vault keeps the partner token until it is regenerated', () async {
    final vault = SecureVault(MemorySecureStore());
    final first = await vault.readApiToken();
    expect(first, startsWith('st_live_'));
    expect(await vault.readApiToken(), first);
    expect(await vault.regenerateApiToken(), isNot(first));
  });
}

/// A Random that returns the given numbers in turn.
class _Repeat implements Random {
  final List<int> values;
  int _i = 0;
  _Repeat(this.values);

  @override
  int nextInt(int max) => values[_i++ % values.length];

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}
