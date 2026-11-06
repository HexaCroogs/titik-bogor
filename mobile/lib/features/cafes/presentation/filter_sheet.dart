import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_pill.dart';
import '../../location/presentation/location_controller.dart';
import 'explore_filters.dart';

Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    barrierColor: AppColors.ink.withValues(alpha: 0.5),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 260),
      curve: AppMotion.emphasized,
    ),
    builder: (_) => const FilterSheet(),
  );
}

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key});

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  static const _options = <int?>[null, 1000, 3000, 5000, 10000];

  late int? _distance = ref.read(exploreFiltersProvider).maxDistanceM;

  String _label(int? meters) => meters == null ? AppStrings.all : '${meters ~/ 1000} km';

  void _apply() {
    final hasLocation = ref.read(locationControllerProvider) is LocationReady;

    ref.read(exploreFiltersProvider.notifier).setMaxDistance(hasLocation ? _distance : null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasLocation = ref.watch(locationControllerProvider.select((s) => s is LocationReady));

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(AppStrings.filterTitle, style: textTheme.titleMedium),
            Text(AppStrings.maxDistance, style: textTheme.labelMedium),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in _options)
                  AppPill(
                    key: Key('distance-${option ?? 'all'}'),
                    label: _label(option),
                    selected: _distance == option,
                    enabled: hasLocation || option == null,
                    onTap: () => setState(() => _distance = option),
                  ),
              ],
            ),
            if (!hasLocation) Text(AppStrings.distanceNeedsLocation, style: textTheme.bodySmall),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppButton(
                    key: const Key('reset-filter'),
                    label: AppStrings.reset,
                    ghost: true,
                    onPressed: () => setState(() => _distance = null),
                  ),
                ),
                Expanded(
                  child: AppButton(
                    key: const Key('apply-filter'),
                    label: AppStrings.apply,
                    onPressed: _apply,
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
