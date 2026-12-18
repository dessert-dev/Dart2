import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/cart/cart_bloc.dart';
import '../providers/diary_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/count_badge.dart';
import 'bookings_screen.dart';
import 'diary_screen.dart';
import 'explore_screen.dart';
import 'home_tab.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';

/// Bottom navigation with live counters (HW9): saved tours and seats in
/// the basket. IndexedStack keeps every tab alive, so the scroll position
/// and the search text survive a tab switch.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = context.watch<HomeTab>();
    final saved = context.select<WishlistProvider, int>((w) => w.count);
    final seats = context.select<CartBloc, int>((b) => b.state.travelers);
    final diary = context.select<DiaryProvider, int>((d) => d.count);

    return Scaffold(
      body: IndexedStack(
        index: tab.value,
        children: const [
          ExploreScreen(),
          SavedScreen(),
          BookingsScreen(),
          DiaryScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.value,
        onDestinationSelected: (i) => tab.value = i,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: CountBadge(
              count: saved,
              child: const Icon(Icons.favorite_border_rounded),
            ),
            selectedIcon: CountBadge(
              count: saved,
              child: const Icon(Icons.favorite_rounded),
            ),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: CountBadge(
              count: seats,
              child: const Icon(Icons.luggage_outlined),
            ),
            selectedIcon: CountBadge(
              count: seats,
              child: const Icon(Icons.luggage_rounded),
            ),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: diary > 0,
              label: Text('$diary'),
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: const Icon(Icons.photo_camera_back_outlined),
            ),
            selectedIcon: const Icon(Icons.photo_camera_back_rounded),
            label: 'Diary',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
