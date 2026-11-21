import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/cafe_style.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/google_maps.dart';
import '../../../core/utils/url_opener.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/rise_in.dart';
import '../data/cafe_models.dart';
import 'cafe_map_providers.dart';
import 'widgets/category_chip.dart';

/// Everything about one cafe. [id] is null if the address was malformed.
class CafeDetailScreen extends ConsumerWidget {
  const CafeDetailScreen({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cafeId = id;

    return Scaffold(
      appBar: AppHeader(
        title: AppStrings.detailTitle,
        onBack: () => context.canPop() ? context.pop() : context.go('/'),
      ),
      body: cafeId == null
          ? const _Message(text: AppStrings.emptyTitle)
          : ref.watch(cafeDetailProvider(cafeId)).when(
                data: (cafe) => _DetailBody(cafe: cafe),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) {
                  if (error is ApiError && error.code == 'NOT_FOUND') {
                    return const _Message(text: AppStrings.emptyTitle);
                  }

                  return _Message(
                    text: AppStrings.loadError,
                    onRetry: () => ref.invalidate(cafeDetailProvider(cafeId)),
                  );
                },
              ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.cafe});

  final CafeDetail cafe;

  Future<void> _openGoogleMaps(BuildContext context, WidgetRef ref) async {
    final uri = googleMapsDirections(latitude: cafe.latitude, longitude: cafe.longitude);

    if (!await ref.read(urlOpenerProvider)(uri) && context.mounted) {
      _showCannotOpen(context);
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Uri? uri) async {
    if (uri == null || !await ref.read(urlOpenerProvider)(uri)) {
      if (context.mounted) _showCannotOpen(context);
    }
  }

  void _showCannotOpen(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.cannotOpen)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final hours = cafe.openingHours;
    final phone = cafe.phone;
    final website = cafe.website;
    final distance = cafe.distanceM;
    final rules = cafe.checkIn;

    final rating = cafe.hasRatings
        ? cafe.ratingAvg.toStringAsFixed(1).replaceAll('.', ',')
        : '\u2013';

    // A heads-up when the user is known to be too far away to check in.
    final tooFarHint = rules != null && !rules.checkedInToday && distance != null && distance > rules.radiusM
        ? AppStrings.checkInHint(formatDistance(distance), rules.radiusM)
        : null;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                RiseIn(
                  key: const ValueKey('rise-photo'),
                  index: 0,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      gradient: cafeGradient(cafe.id),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                RiseIn(
                  key: const ValueKey('rise-info'),
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      CategoryChip(slug: cafe.category.slug, label: cafe.category.name),
                      Text(cafe.name, style: textTheme.headlineSmall),
                      if (cafe.address != null)
                        Text(
                          cafe.address!,
                          style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                        ),
                      if (hours != null)
                        Text(
                          '${AppStrings.openingHours}: ${localizeOpeningHours(hours)}',
                          style: textTheme.bodySmall,
                        ),
                      if (cafe.description != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(cafe.description!, style: textTheme.bodyMedium),
                        ),
                    ],
                  ),
                ),
                RiseIn(
                  key: const ValueKey('rise-stats'),
                  index: 2,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _Stat(
                              value: rating,
                              label: cafe.hasRatings
                                  ? AppStrings.reviewCount(cafe.ratingCount)
                                  : AppStrings.noReviews,
                            ),
                          ),
                          Expanded(
                            child: _Stat(
                              value: distance == null ? '\u2013' : formatDistance(distance),
                              label: AppStrings.fromYou,
                            ),
                          ),
                          if (rules != null)
                            Expanded(
                              child: _Stat(
                                key: const Key('points-stat'),
                                value: AppStrings.checkInPoints(rules.points),
                                label: AppStrings.checkInPointsLabel,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                RiseIn(
                  key: const ValueKey('rise-reviews'),
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(AppStrings.reviewsTitle, style: textTheme.titleMedium),
                      Text(
                        AppStrings.reviewsPlaceholder,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        BottomActionBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (tooFarHint != null)
                Text(
                  tooFarHint,
                  key: const Key('too-far-hint'),
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              if (rules != null)
                AppButton(
                  key: const Key('check-in'),
                  label: rules.checkedInToday ? AppStrings.checkedInToday : AppStrings.checkInHere,
                  onPressed: rules.checkedInToday
                      ? null
                      : () => context.push('/cafes/${cafe.id}/check-in'),
                ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: AppButton(
                      key: const Key('directions'),
                      label: AppStrings.directions,
                      ghost: true,
                      onPressed: () => context.push('/cafes/${cafe.id}/route'),
                    ),
                  ),
                  Expanded(
                    child: AppButton(
                      key: const Key('google-maps'),
                      label: AppStrings.googleMaps,
                      ghost: true,
                      onPressed: () => _openGoogleMaps(context, ref),
                    ),
                  ),
                ],
              ),
              if (phone != null || website != null)
                Row(
                  spacing: 8,
                  children: [
                    if (phone != null)
                      Expanded(
                        child: AppButton(
                          key: const Key('call'),
                          label: AppStrings.call,
                          ghost: true,
                          onPressed: () => _open(context, ref, Uri(scheme: 'tel', path: phone)),
                        ),
                      ),
                    if (website != null)
                      Expanded(
                        child: AppButton(
                          key: const Key('website'),
                          label: AppStrings.website,
                          ghost: true,
                          onPressed: () => _open(context, ref, Uri.tryParse(website)),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 2,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            if (onRetry != null)
              AppButton(key: const Key('detail-retry'), label: AppStrings.tryAgain, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
