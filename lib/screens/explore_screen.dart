import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/cart/cart_bloc.dart';
import '../blocs/tours/tour_bloc.dart';
import '../blocs/tours/tour_event.dart';
import '../blocs/tours/tour_state.dart';
import '../models/sort_mode.dart';
import '../models/tour.dart';
import '../providers/settings_provider.dart';
import '../widgets/count_badge.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_view.dart';
import '../widgets/tour_grid_card.dart';
import '../widgets/tour_list_tile.dart';
import 'home_tab.dart';
import 'tour_detail_screen.dart';

/// The catalog. It only sends events to [TourBloc] and draws its states:
/// spinner -> list / grid -> error with Retry.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

enum _View { list, grid }

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  _View _view = _View.list;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Waits 300 ms after the last key press, so the list is filtered once
  /// per word instead of once per letter.
  void _onSearchChanged(String text) {
    setState(() {}); // shows / hides the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) context.read<TourBloc>().add(SearchToursEvent(text));
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    setState(() {});
    context.read<TourBloc>().add(const SearchToursEvent(''));
  }

  Future<void> _refresh() {
    final done = Completer<void>();
    context.read<TourBloc>().add(RefreshToursEvent(done));
    return done.future;
  }

  void _open(Tour tour, String heroTag) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TourDetailScreen(tour: tour, heroTag: heroTag),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = context.select<SettingsProvider, String>((s) => s.userName);
    final seats = context.select<CartBloc, int>((b) => b.state.travelers);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.isEmpty ? 'Hello, traveler' : 'Hello, $name',
              style: TextStyle(
                fontSize: 13,
                color: muted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Text('Explore Kazakhstan'),
          ],
        ),
        actions: [
          // LW9: AppBar basket icon with a live badge.
          IconButton(
            tooltip: 'Bookings',
            onPressed: () => context.read<HomeTab>().value = HomeTab.bookings,
            icon: CountBadge(
              count: seats,
              child: const Icon(Icons.luggage_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search tours, regions…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          const _CategoryChips(),
          _Toolbar(view: _view, onView: (v) => setState(() => _view = v)),
          Expanded(
            child: BlocBuilder<TourBloc, TourState>(
              builder: (context, state) => switch (state) {
                TourInitial() => const _Loading(),
                TourLoading(previous: null) => const _Loading(),
                TourLoading(:final previous!, :final filters) => Column(
                  children: [
                    const LinearProgressIndicator(minHeight: 2),
                    Expanded(
                      child: _results(TourBloc.apply(previous, filters)),
                    ),
                  ],
                ),
                TourError(:final message) => ErrorView(
                  message: message,
                  onRetry: () =>
                      context.read<TourBloc>().add(const FetchToursEvent()),
                ),
                TourLoaded(:final visible) => _results(visible),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _results(List<Tour> tours) {
    if (tours.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          children: [
            const SizedBox(height: 40),
            EmptyState(
              icon: Icons.travel_explore_rounded,
              title: 'No tours found',
              message: 'Try another word or category.',
              action: OutlinedButton(
                onPressed: () {
                  _clearSearch();
                  context.read<TourBloc>().add(const FilterCategoryEvent(null));
                },
                child: const Text('Show all tours'),
              ),
            ),
          ],
        ),
      );
    }

    // LW8: pull down to reload (lasts at least 1.5 s).
    return RefreshIndicator(
      onRefresh: _refresh,
      child: _view == _View.list
          // LW8 / HW8 Tab 1: ListView.separated.
          ? ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: tours.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => TourListTile(
                tour: tours[i],
                heroTag: 'explore-list-${tours[i].id}',
                onTap: () => _open(tours[i], 'explore-list-${tours[i].id}'),
              ),
            )
          // HW8 Tab 2: 2-column grid with badges.
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.7,
              ),
              itemCount: tours.length,
              itemBuilder: (context, i) => TourGridCard(
                tour: tours[i],
                heroTag: 'explore-grid-${tours[i].id}',
                onTap: () => _open(tours[i], 'explore-grid-${tours[i].id}'),
              ),
            ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text('Loading tours…'),
        ],
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context) {
    final selected = context.select<TourBloc, TourCategory?>(
      (b) => b.state.filters.category,
    );
    void pick(TourCategory? c) =>
        context.read<TourBloc>().add(FilterCategoryEvent(c));

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: selected == null,
              onSelected: (_) => pick(null),
            ),
          ),
          for (final c in TourCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c.label),
                selected: selected == c,
                onSelected: (_) => pick(selected == c ? null : c),
              ),
            ),
        ],
      ),
    );
  }
}

/// "33 tours · sort · list | grid"
class _Toolbar extends StatelessWidget {
  final _View view;
  final ValueChanged<_View> onView;

  const _Toolbar({required this.view, required this.onView});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TourBloc>().state;
    final count = state is TourLoaded ? state.visible.length : null;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      child: Row(
        children: [
          Text(
            count == null ? ' ' : (count == 1 ? '1 tour' : '$count tours'),
            style: TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: LayoutBuilder(
              // A very narrow screen keeps only the sort icon.
              builder: (context, box) => Align(
                alignment: Alignment.centerRight,
                child: PopupMenuButton<SortMode>(
                  tooltip: 'Sort',
                  initialValue: state.filters.sort,
                  onSelected: (m) =>
                      context.read<TourBloc>().add(SortToursEvent(m)),
                  itemBuilder: (_) => [
                    for (final m in SortMode.values)
                      PopupMenuItem(value: m, child: Text(m.label)),
                  ],
                  child: box.maxWidth < 80
                      ? Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.sort_rounded,
                            size: 18,
                            color: muted,
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.sort_rounded, size: 18, color: muted),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  state.filters.sort.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: muted, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
          // HW8: toggle between the list and the grid.
          SegmentedButton<_View>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            segments: const [
              ButtonSegment(
                value: _View.list,
                icon: Icon(Icons.view_list_rounded, size: 20),
                tooltip: 'List',
              ),
              ButtonSegment(
                value: _View.grid,
                icon: Icon(Icons.grid_view_rounded, size: 20),
                tooltip: 'Grid',
              ),
            ],
            selected: {view},
            onSelectionChanged: (s) => onView(s.first),
          ),
        ],
      ),
    );
  }
}
