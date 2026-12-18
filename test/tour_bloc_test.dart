import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:steppe_trails/blocs/tours/tour_bloc.dart';
import 'package:steppe_trails/blocs/tours/tour_event.dart';
import 'package:steppe_trails/blocs/tours/tour_state.dart';
import 'package:steppe_trails/models/sort_mode.dart';
import 'package:steppe_trails/models/tour.dart';

import 'helpers.dart';

void main() {
  final catalog = [
    tourJson(
      1,
      category: 'lakes',
      price: 18000,
      reviews: 50,
      title: 'Big Almaty Lake',
    ),
    tourJson(
      2,
      category: 'canyons',
      price: 24000,
      reviews: 900,
      title: 'Charyn Canyon',
    ),
    tourJson(
      3,
      category: 'lakes',
      price: 52000,
      reviews: 300,
      title: 'Kolsai Lakes',
    ),
    tourJson(
      4,
      category: 'cities',
      price: 9000,
      reviews: 10,
      title: 'Astana Walk',
    ),
  ];

  test('Loading then Loaded, sorted by popularity', () async {
    final bloc = TourBloc(fakeTourService(fakeClient(body: catalog)));
    final states = <TourState>[];
    final sub = bloc.stream.listen(states.add);
    bloc.add(const FetchToursEvent());
    await bloc.stream.firstWhere((s) => s is TourLoaded);
    expect(states.first, isA<TourLoading>());
    final loaded = bloc.state as TourLoaded;
    expect(loaded.visible.map((t) => t.id), [2, 3, 1, 4]);
    await sub.cancel();
    await bloc.close();
  });

  test('no internet gives TourError with a readable message', () async {
    final bloc = TourBloc(fakeTourService(fakeClient(offline: true)));
    bloc.add(const FetchToursEvent());
    final error =
        await bloc.stream.firstWhere((s) => s is TourError) as TourError;
    expect(error.message, contains('No internet'));
    await bloc.close();
  });

  test('server error 500 gives TourError', () async {
    final bloc = TourBloc(fakeTourService(fakeClient(status: 500)));
    bloc.add(const FetchToursEvent());
    final error =
        await bloc.stream.firstWhere((s) => s is TourError) as TourError;
    expect(error.message, contains('500'));
    await bloc.close();
  });

  test(
    'FilterCategoryEvent sends ?category= and keeps only that category',
    () async {
      final requests = <Uri>[];
      final bloc = TourBloc(
        fakeTourService(fakeClient(body: catalog, requests: requests)),
      );
      bloc.add(const FilterCategoryEvent(TourCategory.lakes));
      final loaded =
          await bloc.stream.firstWhere((s) => s is TourLoaded) as TourLoaded;
      expect(requests.last.queryParameters['category'], 'lakes');
      expect(loaded.visible.map((t) => t.id), unorderedEquals([1, 3]));
      await bloc.close();
    },
  );

  test('search and sort only re-filter, no new request', () async {
    final requests = <Uri>[];
    final bloc = TourBloc(
      fakeTourService(fakeClient(body: catalog, requests: requests)),
    );
    bloc.add(const FetchToursEvent());
    await bloc.stream.firstWhere((s) => s is TourLoaded);
    bloc.add(const SortToursEvent(SortMode.priceLow));
    bloc.add(const SearchToursEvent('LAKE'));
    await Future<void>.delayed(Duration.zero);
    final loaded = bloc.state as TourLoaded;
    expect(loaded.visible.map((t) => t.id), [1, 3]);
    expect(requests, hasLength(1));
    await bloc.close();
  });

  test('refresh keeps the list on screen and waits the minimum time', () async {
    final bloc = TourBloc(
      fakeTourService(fakeClient(body: catalog)),
      minRefresh: const Duration(milliseconds: 50),
    );
    bloc.add(const FetchToursEvent());
    await bloc.stream.firstWhere((s) => s is TourLoaded);
    final states = <TourState>[];
    final sub = bloc.stream.listen(states.add);
    final watch = Stopwatch()..start();
    final done = Completer<void>();
    bloc.add(RefreshToursEvent(done));
    await done.future;
    expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(45));
    expect(states.whereType<TourLoading>(), isEmpty);
    await sub.cancel();
    await bloc.close();
  });
}
