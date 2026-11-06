import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'explore_filters.dart';
import 'filter_sheet.dart';
import 'widgets/cafe_card.dart';

/// The "Jelajah Bogor" screen: search, category chips, and the list of cafes.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;
  int _view = 0; // 0 = list, 1 = map (arrives in the next step)
  bool _promptDismissed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);

    // Picks up the position if permission was granted earlier. Never prompts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(locationControllerProvider.notifier).restore();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 300) {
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filters = ref.watch(exploreFiltersProvider);
    final list = ref.watch(cafeListControllerProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <CafeCategory>[];
    final locationState = ref.watch(locationControllerProvider);
    final filterController = ref.read(exploreFiltersProvider.notifier);
    final total = list.value?.total;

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
                    _FilterButton(onTap: () => showFilterSheet(context)),
                  ],
                ),
                ?_locationPrompt(locationState),
                if (list.isLoading && list.hasValue) const LinearProgressIndicator(minHeight: 2),
              ],
            ),
          ),
        ),
        ..._results(list),
      ],
    );
  }

  List<Widget> _results(AsyncValue<CafeListState> list) {
    if (_view == 1) {
      return const [
        SliverPadding(
          padding: EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text(AppStrings.mapSoon)),
              ),
            ),
          ),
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
      return const [SliverToBoxAdapter(child: _EmptyView())];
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
              child: CafeCard(cafe: cafe),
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

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
      child: InkWell(
        key: const Key('open-filter'),
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 36,
          height: 36,
          child: Icon(Icons.tune, size: 18, color: AppColors.ink, semanticLabel: AppStrings.filterTitle),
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
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          Text(AppStrings.emptyTitle, style: textTheme.titleMedium),
          Text(
            AppStrings.emptyBody,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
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
