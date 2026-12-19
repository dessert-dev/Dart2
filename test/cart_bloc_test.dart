import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steppe_trails/blocs/cart/cart_bloc.dart';
import 'package:steppe_trails/blocs/cart/cart_event.dart';

import 'helpers.dart';

void main() {
  late SharedPreferences prefs;
  final saturday = DateTime(2027, 1, 9);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('same tour and date is one line; another date is a new line', () async {
    final bloc = CartBloc(prefs: prefs);
    bloc.add(AddTourEvent(tour(1), saturday));
    bloc.add(AddTourEvent(tour(1), saturday, travelers: 2));
    bloc.add(AddTourEvent(tour(1), DateTime(2027, 1, 10)));
    await settle();
    expect(bloc.state.items, hasLength(2));
    expect(bloc.state.items.first.travelers, 3);
    expect(bloc.state.travelers, 4);
    expect(bloc.state.subtotal, 40000);
    expect(bloc.state.fee, 2000);
    expect(bloc.state.total, 42000);
    await bloc.close();
  });

  test('travelers stay between 1 and 10', () async {
    final bloc = CartBloc(prefs: prefs);
    bloc.add(AddTourEvent(tour(1), saturday));
    await settle();
    final key = bloc.state.items.single.key;
    bloc.add(ChangeTravelersEvent(key, -1));
    await settle();
    expect(bloc.state.items.single.travelers, 1);
    bloc.add(ChangeTravelersEvent(key, 20));
    await settle();
    expect(bloc.state.items.single.travelers, 10);
    await bloc.close();
  });

  test('never more travelers than the free seats (limit)', () async {
    final bloc = CartBloc(prefs: prefs);
    bloc.add(AddTourEvent(tour(1), saturday, travelers: 2, limit: 3));
    bloc.add(AddTourEvent(tour(1), saturday, travelers: 2, limit: 3));
    await settle();
    expect(bloc.state.items.single.travelers, 3);
    expect(bloc.state.travelersFor(1, saturday), 3);
    expect(bloc.state.travelersFor(2, saturday), 0);

    final key = bloc.state.items.single.key;
    bloc.add(ChangeTravelersEvent(key, 1, limit: 3));
    await settle();
    expect(bloc.state.items.single.travelers, 3);
    // Over the limit (seats taken elsewhere): "minus" still works.
    bloc.add(ChangeTravelersEvent(key, -1, limit: 1));
    await settle();
    expect(bloc.state.items.single.travelers, 2);

    // Sold out: nothing is added.
    bloc.add(AddTourEvent(tour(2), saturday, limit: 0));
    await settle();
    expect(bloc.state.items, hasLength(1));
    await bloc.close();
  });

  test('remove + undo puts the line back in place', () async {
    final bloc = CartBloc(prefs: prefs);
    bloc.add(AddTourEvent(tour(1), saturday));
    bloc.add(AddTourEvent(tour(2), saturday));
    bloc.add(AddTourEvent(tour(3), saturday));
    await settle();
    final middle = bloc.state.items[1];
    bloc.add(RemoveBookingEvent(middle.key));
    await settle();
    expect(bloc.state.items.map((i) => i.tour.id), [1, 3]);
    bloc.add(RestoreBookingEvent(middle, 1));
    await settle();
    expect(bloc.state.items.map((i) => i.tour.id), [1, 2, 3]);
    await bloc.close();
  });

  test('clear + undo', () async {
    final bloc = CartBloc(prefs: prefs);
    bloc.add(AddTourEvent(tour(1), saturday));
    await settle();
    final backup = bloc.state.items;
    bloc.add(const ClearCartEvent());
    await settle();
    expect(bloc.state.isEmpty, isTrue);
    bloc.add(RestoreCartEvent(backup));
    await settle();
    expect(bloc.state.items, hasLength(1));
    await bloc.close();
  });

  test('HW11: a new bloc (app restarted) restores the basket', () async {
    final first = CartBloc(prefs: prefs);
    first.add(AddTourEvent(tour(1), saturday, travelers: 2));
    first.add(AddTourEvent(tour(2, price: 5000), saturday));
    await settle();
    await first.close();

    final restarted = CartBloc(prefs: prefs);
    expect(restarted.state.items, hasLength(2));
    expect(restarted.state.travelers, 3);
    expect(restarted.state.subtotal, 25000);
    await restarted.close();
  });

  test('damaged saved data gives an empty basket, not a crash', () async {
    SharedPreferences.setMockInitialValues({'cart.items': '{not json'});
    final broken = await SharedPreferences.getInstance();
    final bloc = CartBloc(prefs: broken);
    expect(bloc.state.isEmpty, isTrue);
    await bloc.close();
  });
}
