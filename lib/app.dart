import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'blocs/auth/auth_cubit.dart';
import 'blocs/auth/auth_state.dart';
import 'blocs/cart/cart_bloc.dart';
import 'blocs/tours/tour_bloc.dart';
import 'blocs/tours/tour_event.dart';
import 'providers/diary_provider.dart';
import 'providers/packing_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/trips_provider.dart';
import 'providers/wishlist_provider.dart';
import 'screens/home_shell.dart';
import 'screens/home_tab.dart';
import 'screens/login_screen.dart';
import 'services/secure_vault.dart';
import 'services/tour_service.dart';
import 'services/weather_service.dart';
import 'theme/app_theme.dart';

/// Steppe Trails: tours across Kazakhstan.
///
///   BLoC     : login (AuthCubit), booking basket (CartBloc),
///              catalog (TourBloc)
///   Provider : settings, wishlist, trips, packing list, travel diary
///
/// Everything sits ABOVE MaterialApp, so every route reaches the same
/// state.
class SteppeTrailsApp extends StatelessWidget {
  final SharedPreferences prefs;
  final SecureVault vault;
  final Session? savedSession;

  /// Injectable for tests (fake HTTP clients).
  final TourService? tourService;
  final WeatherService? weatherService;

  /// Simulated login latency (tests pass Duration.zero).
  final Duration authDelay;

  const SteppeTrailsApp({
    super.key,
    required this.prefs,
    this.vault = const SecureVault(),
    this.savedSession,
    this.tourService,
    this.weatherService,
    this.authDelay = const Duration(milliseconds: 1200),
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<TourService>(create: (_) => tourService ?? TourService()),
        Provider<WeatherService>(
          create: (_) => weatherService ?? WeatherService(),
        ),
        Provider<SecureVault>.value(value: vault),
        ChangeNotifierProvider(create: (_) => HomeTab()),
        ChangeNotifierProvider(create: (_) => SettingsProvider(prefs)),
        ChangeNotifierProvider(create: (_) => WishlistProvider(prefs)),
        ChangeNotifierProvider(create: (_) => TripsProvider(prefs)),
        ChangeNotifierProvider(create: (_) => PackingProvider(prefs)),
        ChangeNotifierProvider(create: (_) => DiaryProvider(prefs)),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                AuthCubit(vault, savedSession: savedSession, delay: authDelay),
          ),
          BlocProvider(create: (_) => CartBloc(prefs: prefs)),
          // Lazy: the first request goes out when Explore first reads it.
          BlocProvider(
            create: (context) =>
                TourBloc(context.read<TourService>())
                  ..add(const FetchToursEvent()),
          ),
        ],
        child: Builder(
          builder: (context) {
            final dark = context.select<SettingsProvider, bool>(
              (s) => s.isDarkMode,
            );
            // Decided once, from the session restored in main().
            final loggedIn = context.read<AuthCubit>().state is AuthSuccess;
            return MaterialApp(
              title: 'Steppe Trails',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: loggedIn ? const HomeShell() : const LoginScreen(),
            );
          },
        ),
      ),
    );
  }
}
