import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/star_rating.dart';
import '../../cafes/data/cafe_models.dart';
import '../data/review_models.dart';
import 'review_list_controller.dart';
import 'review_sheet.dart';

/// The "Ulasan" part of the cafe detail: the user's own review pinned on top,
/// a button to write or edit it, and everybody else's reviews below.
class ReviewsSection extends ConsumerWidget {
  const ReviewsSection({super.key, required this.cafe});

  final CafeDetail cafe;

  void _open(BuildContext context, {Review? existing}) {
    showReviewSheet(context, cafeId: cafe.id, cafeName: cafe.name, existing: existing);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final access = cafe.review;
    final mine = access.myReview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(AppStrings.reviewsTitle, style: textTheme.titleMedium),
        if (!access.canReview)
          Text(
            AppStrings.reviewNeedsCheckIn,
            key: const Key('review-needs-check-in'),
            style: textTheme.bodySmall,
          )
        else if (mine == null)
          AppButton(
            key: const Key('write-review'),
            label: AppStrings.writeReview,
            ghost: true,
            onPressed: () => _open(context),
          ),
        if (mine != null)
          _ReviewCard(
            key: const Key('my-review'),
            review: mine,
            onEdit: () => _open(context, existing: mine),
          ),
        _ReviewList(cafe: cafe),
      ],
    );
  }
}

class _ReviewList extends ConsumerWidget {
  const _ReviewList({required this.cafe});

  final CafeDetail cafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    // The rating count only counts reviews people can see, so zero means there is
    // nothing to load.
    if (cafe.ratingCount == 0) {
      if (cafe.review.myReview != null) return const SizedBox.shrink();

      return Text(
        cafe.review.canReview ? AppStrings.reviewsEmptyFirst : AppStrings.reviewsEmptyOthers,
        key: const Key('reviews-empty'),
        style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
      );
    }

    return ref.watch(reviewListProvider(cafe.id)).when(
          skipLoadingOnReload: true,
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                AppStrings.reviewsLoadError,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
              ),
              AppButton(
                key: const Key('reviews-retry'),
                label: AppStrings.tryAgain,
                ghost: true,
                onPressed: () => ref.invalidate(reviewListProvider(cafe.id)),
              ),
            ],
          ),
          data: (state) {
            // The user's own review is already pinned above the list.
            final others = [
              for (final review in state.items)
                if (!review.isMine) review,
            ];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final review in others) _ReviewCard(key: Key('review-${review.id}'), review: review),
                if (state.loadingMore)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  if (state.loadMoreFailed)
                    Text(
                      AppStrings.reviewsLoadError,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.red),
                    ),
                  if (state.hasMore)
                    AppButton(
                      key: const Key('reviews-more'),
                      label: AppStrings.loadMore,
                      ghost: true,
                      onPressed: () => ref.read(reviewListProvider(cafe.id).notifier).loadMore(),
                    ),
                ],
              ],
            );
          },
        );
  }
}

String _initial(String? username) {
  if (username == null || username.isEmpty) return '?';

  return String.fromCharCode(username.runes.first).toUpperCase();
}

/// One review. The user's own is tinted, like their row on the leaderboard,
/// and has an "Ubah" button when [onEdit] is given.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({super.key, required this.review, this.onEdit});

  final Review review;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final created = review.createdAt;
    final comment = review.comment;
    final mine = review.isMine;

    return Card(
      color: mine ? AppColors.rust.withValues(alpha: 0.08) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: mine ? AppColors.rust : AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 10,
              children: [
                AppAvatar(initials: _initial(review.username), size: 36),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mine ? AppStrings.yourReview : '@${review.username ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                      ),
                      if (created != null) Text(formatDate(created), style: textTheme.bodySmall),
                    ],
                  ),
                ),
                StarRating(rating: review.rating),
              ],
            ),
            if (comment != null) Text(comment, style: textTheme.bodyMedium),
            if (onEdit != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('edit-review'),
                  onPressed: onEdit,
                  child: const Text(AppStrings.edit),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
