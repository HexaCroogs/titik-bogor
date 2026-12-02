import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_pill.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../../core/widgets/rise_in.dart';
import '../../location/data/location_service.dart';
import '../../location/presentation/location_controller.dart';
import '../data/cafe_models.dart';
import '../data/cafe_repository.dart';
import 'cafe_list_controller.dart';
import 'cafe_map_view.dart';
import 'explore_filters.dart';
import 'filter_sheet.dart';
import 'widgets/cafe_card.dart';

/// The "Jelajah Bogor" screen: search, category chips, and the list or map of cafes.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;
  int _view = 0; // 0 = list, 1 = map
  bool _promptDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);

    // Picks up the position if permission was granted earlier. Never prompts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(locationControllerProvider.notifier).restore();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Coming back to the app (for example from the phone's settings) re-checks
  /// the location, unless it is already known.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    final location = ref.read(locationControllerProvider);

    if (location is LocationReady || location is LocationLoading) return;

    ref.read(locationControllerProvider.notifier).restore();
  }

  void _onScroll() {
    if (_view != 0 || !_scroll.hasClients) return;

    if (_scroll.position.extentAfter < 300) {
      ref.read(cafeListControllerProvider.notifier).loadMore();
    }
  }

  void _onQueryChanged(String value) {
    // Wait for a pause in typing so we do not ask the server on every key.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(exploreFiltersProvider.notifier).setQuery(value.trim());
    });
  }

  /// What the location button does depends on why the location is not known.
  void _onLocationButton(LocationState state) {
    final controller = ref.read(locationControllerProvider.notifier);
    final service = ref.read(locationServiceProvider);

    switch (state) {
      case LocationReady():
        controller.refresh();
      case LocationLoading():
        break;
      case LocationUnavailable(:final reason):
        switch (reason) {
          case LocationStatus.deniedForever:
            service.openAppSettings();
          case LocationStatus.serviceDisabled:
            service.openLocationSettings();
          case LocationStatus.denied || LocationStatus.granted:
            controller.request();
        }
      case LocationIdle() || LocationFailed():
        controller.request();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filters = ref.watch(exploreFiltersProvider);
    final list = ref.watch(cafeListControllerProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <CafeCategory>[];
    final locationState = ref.watch(locationControllerProvider);
    final filterController = ref.read(exploreFiltersProvider.notifier);
    final total = list.value?.total;
    final locationReady = locationState is LocationReady;

    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(AppStrings.exploreTitle, style: textTheme.titleLarge)),
                    if (total != null)
                      Text(AppStrings.exploreCount(total), style: textTheme.bodySmall),
                  ],
                ),
                TextField(
                  key: const Key('search'),
                  controller: _search,
                  onChanged: _onQueryChanged,
                  textInputAction: TextInputAction.search,
                  style: textTheme.bodyMedium,
                  decoration: const InputDecoration(hintText: AppStrings.searchHint),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppPill(
                      key: const Key('chip-all'),
                      label: AppStrings.all,
                      selected: filters.categoryId == null,
                      onTap: () => filterController.setCategory(null),
                    ),
                    for (final category in categories)
                      AppPill(
                        key: Key('chip-${category.id}'),
                        label: category.name,
                        selected: filters.categoryId == category.id,
                        onTap: () => filterController.setCategory(category.id),
                      ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AppSegmented(
                        labels: const [AppStrings.viewList, AppStrings.viewMap],
                        index: _view,
                        onChanged: (index) => setState(() => _view = index),
                      ),
                    ),
                    _RoundButton(
                      key: const Key('location-button'),
                      icon: locationReady ? Icons.my_location : Icons.location_off,
                      color: locationReady ? AppColors.rust : AppColors.muted,
                      label: locationReady ? AppStrings.myLocation : AppStrings.allowLocation,
                      busy: locationState is LocationLoading,
                      onTap: () => _onLocationButton(locationState),
                    ),
                    _RoundButton(
                      key: const Key('open-filter'),
                      icon: Icons.tune,
                      label: AppStrings.filterTitle,
                      marked: filters.hasLimits,
                      onTap: () => showFilterSheet(context),
                    ),
                  ],
                ),
                ?_locationPrompt(locationState),
                if (list.isLoading && list.hasValue) const LinearProgressIndicator(minHeight: 2),
              ],
            ),
          ),
        ),
        ..._results(list, filters, categories),
      ],
    );
  }

  List<Widget> _results(
    AsyncValue<CafeListState> list,
    ExploreFilters filters,
    List<CafeCategory> categories,
  ) {
    if (_view == 1) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(child: CafeMapView(categories: categories)),
        ),
      ];
    }

    final data = list.value;

    if (data == null) {
      if (list.hasError) {
        return [
          SliverToBoxAdapter(
            child: _ErrorView(onRetry: () => ref.invalidate(cafeListControllerProvider)),
          ),
        ];
      }

      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }

    if (data.items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _EmptyView(
            minRating: filters.minRating,
            onClearRating: () => ref.read(exploreFiltersProvider.notifier).setMinRating(null),
          ),
        ),
      ];
    }

    final hasFooter = data.loadingMore || data.loadMoreError != null;

    return [
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverList.separated(
          itemCount: data.items.length + (hasFooter ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index >= data.items.length) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: data.loadMoreError != null
                      ? Text(data.loadMoreError!)
                      : const CircularProgressIndicator(),
                ),
              );
            }

            final cafe = data.items[index];

            return RiseIn(
              key: ValueKey('cafe-${cafe.id}'),
              index: math.min(index, 10),
              child: CafeCard(cafe: cafe, onTap: () => context.push('/cafes/${cafe.id}')),
            );
          },
        ),
      ),
    ];
  }

  Widget? _locationPrompt(LocationState state) {
    if (_promptDismissed) return null;

    final controller = ref.read(locationControllerProvider.notifier);
    final service = ref.read(locationServiceProvider);

    Widget prompt(String message, String label, VoidCallback onPressed) {
      return _PromptCard(
        message: message,
        primaryLabel: label,
        onPrimary: onPressed,
        onDismiss: () => setState(() => _promptDismissed = true),
      );
    }

    return switch (state) {
      LocationIdle() => prompt(
          AppStrings.locationPrompt,
          AppStrings.allowLocation,
          () => controller.request(),
        ),
      LocationUnavailable(:final reason) => switch (reason) {
          LocationStatus.denied => prompt(
              AppStrings.locationDenied,
              AppStrings.allowLocation,
              () => controller.request(),
            ),
          LocationStatus.deniedForever => prompt(
              AppStrings.locationBlocked,
              AppStrings.openSettings,
              () => service.openAppSettings(),
            ),
          LocationStatus.serviceDisabled => prompt(
              AppStrings.locationOff,
              AppStrings.turnOnLocation,
              () => service.openLocationSettings(),
            ),
          LocationStatus.granted => null,
        },
      LocationFailed() => prompt(
          AppStrings.locationFailed,
          AppStrings.tryAgain,
          () => controller.request(),
        ),
      LocationLoading() || LocationReady() => null,
    };
  }
}

/// A round button beside the view toggle (design: `.ib`).
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.ink,
    this.busy = false,
    this.marked = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool busy;

  /// Shows a small dot: something behind this button is switched on.
  final bool marked;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(9),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, size: 18, color: color, semanticLabel: label),
              if (marked)
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    key: const Key('filter-active'),
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.rust,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.card, width: 1.5),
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

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onDismiss,
  });

  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(message, style: Theme.of(context).textTheme.bodyMedium),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppButton(
                    key: const Key('allow-location'),
                    label: primaryLabel,
                    onPressed: onPrimary,
                  ),
                ),
                Expanded(
                  child: AppButton(
                    key: const Key('dismiss-location'),
                    label: AppStrings.later,
                    ghost: true,
                    onPressed: onDismiss,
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

class _EmptyView extends StatelessWidget {
  const _EmptyView({this.minRating, this.onClearRating});

  /// Set when the list is empty because of a minimum rating: then there is a
  /// different message and a way to take the rating filter off.
  final double? minRating;
  final VoidCallback? onClearRating;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filtered = minRating != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        spacing: 8,
        children: [
          Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Color(0x33D89A3F), shape: BoxShape.circle),
            child: const Text('\u{1F50D}', style: TextStyle(fontSize: 40)),
          ),
          Text(
            filtered ? AppStrings.emptyRatingTitle : AppStrings.emptyTitle,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          Text(
            filtered ? AppStrings.emptyRatingBody : AppStrings.emptyBody,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          if (filtered)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AppButton(
                key: const Key('clear-rating-filter'),
                label: AppStrings.clearRatingFilter,
                ghost: true,
                onPressed: onClearRating,
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 12,
        children: [
          Text(
            AppStrings.loadError,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.red),
          ),
          AppButton(key: const Key('retry'), label: AppStrings.tryAgain, onPressed: onRetry),
        ],
      ),
    );
  }
}
