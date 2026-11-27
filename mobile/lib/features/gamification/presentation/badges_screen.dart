import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/main_header.dart';
import '../../../core/widgets/pop_circle.dart';
import '../../../core/widgets/progress_bar.dart';
import '../../../core/widgets/rise_in.dart';
import '../../../core/widgets/screen_heading.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/gamification_models.dart';
import '../data/gamification_repository.dart';

/// The "Badge" tab: every badge, what is earned, and the progress towards the rest.
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(badgesProvider);

    try {
      await ref.read(badgesProvider.future);
    } on Exception {
      // The screen shows the error itself.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: MainHeader(
        initials: user?.initials ?? '?',
        onProfile: () => context.go('/profile'),
      ),
      body: ref.watch(badgesProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    Text(
                      AppStrings.badgesLoadError,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.red),
                    ),
                    AppButton(
                      key: const Key('retry'),
                      label: AppStrings.tryAgain,
                      onPressed: () => ref.invalidate(badgesProvider),
                    ),
                  ],
                ),
              ),
            ),
            data: (collection) => RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: ListView(
                key: const Key('badges-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      ScreenHeading(
                        eyebrow: AppStrings.badgesEyebrow,
                        title: AppStrings.badgesTitle,
                        subtitle: AppStrings.badgesCollected(collection.earned, collection.total),
                      ),
                      GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.95,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final (index, badge) in sortBadgesForDisplay(collection.badges).indexed)
                            RiseIn(
                              key: ValueKey('rise-${badge.code}'),
                              index: index > 10 ? 10 : index,
                              child: _BadgeCard(
                                badge: badge,
                                onTap: () => showBadgeSheet(context, badge),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge, required this.onTap});

  final BadgeInfo badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Opacity(
      opacity: badge.earned ? 1 : 0.6,
      child: Card(
        key: Key('badge-${badge.code}'),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(badge.icon, style: const TextStyle(fontSize: 28)),
                Text(
                  badge.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                ),
                Text(
                  badge.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
                const Spacer(),
                _status(textTheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _status(TextTheme textTheme) {
    if (badge.earned) return const _Chip(label: AppStrings.earnedChip, color: AppColors.green);

    final progress = badge.progress;

    if (progress == null) return const _Chip(label: AppStrings.lockedChip, color: AppColors.muted);

    return ProgressBar(key: Key('progress-${badge.code}'), value: progress.ratio);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

/// Opens the details of one badge from the bottom.
Future<void> showBadgeSheet(BuildContext context, BadgeInfo badge) {
  return showModalBottomSheet<void>(
    context: context,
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
    builder: (_) => _BadgeSheet(badge: badge),
  );
}

class _BadgeSheet extends StatelessWidget {
  const _BadgeSheet({required this.badge});

  final BadgeInfo badge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = badge.progress;
    final earnedAt = badge.earnedAt;

    return SafeArea(
      top: false,
      child: Padding(
        key: const Key('badge-sheet'),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Center(
              child: PopCircle(
                tint: const Color(0x33D89A3F),
                size: 88,
                child: Text(badge.icon, style: const TextStyle(fontSize: 38)),
              ),
            ),
            Text(badge.name, textAlign: TextAlign.center, style: textTheme.headlineSmall),
            Text(
              badge.description,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            if (badge.earned && earnedAt != null)
              Text(
                AppStrings.earnedOn(formatDate(earnedAt)),
                textAlign: TextAlign.center,
                style: textTheme.labelLarge?.copyWith(color: AppColors.green),
              )
            else if (progress != null) ...[
              ProgressBar(value: progress.ratio),
              Text(
                AppStrings.badgeProgress(progress.current, progress.target),
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ] else
              Text(
                AppStrings.lockedChip,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            AppButton(
              key: const Key('badge-sheet-close'),
              label: AppStrings.close,
              ghost: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
