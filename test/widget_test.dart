import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steppe_trails/app.dart';
import 'package:steppe_trails/screens/explore_screen.dart';
import 'package:steppe_trails/services/secure_vault.dart';

import 'helpers.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget app({bool offline = false, Session? session, SecureVault? vault}) {
    final client = fakeClient(
      offline: offline,
      body: [
        for (var i = 1; i <= 32; i++) tourJson(i, title: 'Tour number $i'),
      ],
    );
    return SteppeTrailsApp(
      prefs: prefs,
      vault: vault ?? SecureVault(MemorySecureStore()),
      savedSession: session,
      tourService: fakeTourService(client),
      weatherService: fakeWeatherService(client),
      authDelay: Duration.zero,
    );
  }

  const session = Session(email: 'traveler@narxoz.kz', token: 't');

  testWidgets('wrong password shows a SnackBar, demo account logs in', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Log in to book your trip'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    final loginButton = find.byKey(const ValueKey('loginButton'));

    // The form checks the e-mail format before the Cubit is called.
    await tester.enterText(find.byKey(const ValueKey('emailField')), 'abc');
    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('At least 6 characters'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'traveler@narxoz.kz',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'wrong-pass',
    );
    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('Wrong email or password'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('demoHint')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demoHint')));
    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pumpAndSettle();
    expect(find.byType(ExploreScreen), findsOneWidget);
    expect(find.text('Hello, Traveler'), findsOneWidget);
  });

  testWidgets('a saved session opens the catalog with 32 tours', (
    tester,
  ) async {
    await tester.pumpWidget(app(session: session));
    await tester.pumpAndSettle();
    expect(find.text('32 tours'), findsOneWidget);
    expect(find.text('Tour number 1'), findsOneWidget);

    // Grid view.
    await tester.tap(find.byTooltip('Grid'));
    await tester.pumpAndSettle();
    expect(find.text('Tour number 1'), findsOneWidget);
  });

  testWidgets('no overflow on a 360 dp phone: list, grid, tour, basket', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2220); // 360 x 740 dp
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(session: session));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Grid'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tour number 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to basket'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bookings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline: error screen, then Retry', (tester) async {
    await tester.pumpWidget(app(session: session, offline: true));
    await tester.pumpAndSettle();
    expect(find.text('Could not load tours'), findsOneWidget);
    expect(find.text('Retry Connection'), findsOneWidget);
  });

  testWidgets('add to bookings updates the badge, swipe deletes with UNDO', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(session: session));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tour number 1'));
    await tester.pumpAndSettle();
    expect(find.text('12°C'), findsOneWidget); // weather endpoint
    final scroll = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byTooltip('One traveler more'),
      300,
      scrollable: scroll,
    );
    await tester.tap(find.byTooltip('One traveler more'));
    await tester.pump();
    await tester.tap(find.text('Add to basket'));
    await tester.pumpAndSettle();
    // Badge on the detail screen AppBar.
    expect(find.text('2'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bookings').last);
    await tester.pumpAndSettle();
    expect(find.text('Basket (1)'), findsOneWidget);

    await tester.drag(find.text('Tour number 1'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Your basket is empty'), findsOneWidget);
    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('Basket (1)'), findsOneWidget);
  });
}
