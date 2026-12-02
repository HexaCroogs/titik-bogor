import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/star_rating.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../cafes/presentation/cafe_list_controller.dart';
import '../../cafes/presentation/cafe_map_providers.dart';
import '../../gamification/data/gamification_repository.dart';
import '../../gamification/presentation/badge_toast.dart';
import '../../notifications/presentation/notification_list_controller.dart';
import '../data/review_models.dart';
import '../data/review_repository.dart';
import 'review_list_controller.dart';

/// Opens the form to write a review, or to edit or delete [existing].
/// [initialRating] pre-selects stars, for the quick stars after a check-in.
///
/// The sheet does everything itself: it sends the review, refreshes the screens
/// that show it, and tells the user what happened.
Future<void> showReviewSheet(
  BuildContext context, {
  required int cafeId,
  required String cafeName,
  Review? existing,
  int initialRating = 0,
}) {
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
    builder: (_) => ReviewSheet(
      cafeId: cafeId,
      cafeName: cafeName,
      existing: existing,
      initialRating: initialRating,
    ),
  );
}

class ReviewSheet extends ConsumerStatefulWidget {
  const ReviewSheet({
    super.key,
    required this.cafeId,
    required this.cafeName,
    this.existing,
    this.initialRating = 0,
  });

  final int cafeId;
  final String cafeName;
  final Review? existing;
  final int initialRating;

  @override
  ConsumerState<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<ReviewSheet> {
  late int _rating = widget.existing?.rating ?? widget.initialRating;
  late final TextEditingController _comment = TextEditingController(
    text: widget.existing?.comment ?? '',
  );

  bool _busy = false;
  bool _confirmingDelete = false;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  String _messageFor(ApiError error, String fallback) {
    if (error.fieldError('comment') != null) return AppStrings.reviewCommentTooLong;
    if (error.fieldError('rating') != null) return AppStrings.reviewRatingRequired;

    return switch (error.code) {
      'REVIEW_REQUIRES_CHECK_IN' => AppStrings.reviewNeedsCheckInError,
      'REVIEW_ALREADY_EXISTS' => AppStrings.reviewAlreadyExists,
      'EMAIL_NOT_VERIFIED' => AppStrings.emailNotVerifiedError,
      'TOO_MANY_REQUESTS' => AppStrings.rateLimitBody,
      'NETWORK_ERROR' => AppStrings.offlineBody,
      'NOT_FOUND' => AppStrings.notFoundBody,
      _ => fallback,
    };
  }

  /// Everything on screen that shows reviews or ratings needs to load again.
  Future<void> _refreshApp({required bool badgesChanged}) async {
    ref.invalidate(cafeDetailProvider(widget.cafeId));
    ref.invalidate(reviewListProvider(widget.cafeId));

    // The rating on the cards in the explore list changed too.
    ref.invalidate(cafeListControllerProvider);

    if (!badgesChanged) return;

    ref.invalidate(badgesProvider);

    // The new badge is in the inbox.
    ref.invalidate(unreadNotificationsProvider);
    ref.invalidate(notificationListControllerProvider);

    try {
      await ref.read(authControllerProvider.notifier).refreshUser();
    } on Exception {
      // The badge count on the profile refreshes the next time the app starts.
    }
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      setState(() => _error = AppStrings.reviewRatingRequired);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final text = _comment.text.trim();
    final comment = text.isEmpty ? null : text;
    final existing = widget.existing;
    final repository = ref.read(reviewRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);

    try {
      final saved = existing == null
          ? await repository.create(widget.cafeId, rating: _rating, comment: comment)
          : await repository.update(existing.id, rating: _rating, comment: comment);

      await _refreshApp(badgesChanged: saved.newBadges.isNotEmpty);

      messenger.showSnackBar(
        SnackBar(
          content: Text(existing == null ? AppStrings.reviewSaved : AppStrings.reviewUpdated),
        ),
      );
      navigator.pop();

      // A new badge is news of its own, so it gets its own notice above the screen.
      showBadgeToasts(overlay, saved.newBadges);
    } on ApiError catch (error) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = _messageFor(error, AppStrings.reviewSaveError);
      });

      // The server says there already is a review: load it, so the screen offers to edit it.
      if (error.code == 'REVIEW_ALREADY_EXISTS') {
        ref.invalidate(cafeDetailProvider(widget.cafeId));
      }
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    final repository = ref.read(reviewRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      await repository.delete(existing.id);
      await _refreshApp(badgesChanged: false);

      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.reviewDeleted)));
      navigator.pop();
    } on ApiError catch (error) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _confirmingDelete = false;
        _error = _messageFor(error, AppStrings.reviewDeleteError);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      // Closing the sheet while the review is on its way would hide the result.
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('review-sheet'),
          padding: EdgeInsets.fromLTRB(16, 20, 16, 24 + keyboard),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    _editing ? AppStrings.editReview : AppStrings.writeReview,
                    style: textTheme.titleMedium,
                  ),
                  Text(
                    widget.cafeName,
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
              Column(
                spacing: 2,
                children: [
                  StarPicker(
                    rating: _rating,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() {
                              _rating = value;
                              _error = null;
                            }),
                  ),
                  Text(
                    _rating == 0 ? AppStrings.ratingHint : AppStrings.ratingLabel(_rating),
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
              TextField(
                key: const Key('review-comment'),
                controller: _comment,
                enabled: !_busy,
                minLines: 3,
                maxLines: 4,
                maxLength: reviewMaxLength,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: textTheme.bodyMedium,
                decoration: const InputDecoration(hintText: AppStrings.reviewCommentHint),
              ),
              if (_error != null)
                Text(
                  _error!,
                  key: const Key('review-error'),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.red),
                ),
              ..._actions(textTheme),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(TextTheme textTheme) {
    if (_confirmingDelete) {
      return [
        Text(AppStrings.deleteReviewBody, style: textTheme.bodyMedium),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: AppButton(
                key: const Key('review-delete-cancel'),
                label: AppStrings.cancel,
                ghost: true,
                onPressed: _busy ? null : () => setState(() => _confirmingDelete = false),
              ),
            ),
            Expanded(
              child: AppButton(
                key: const Key('review-delete-confirm'),
                label: AppStrings.deleteReviewConfirm,
                danger: true,
                loading: _busy,
                onPressed: _delete,
              ),
            ),
          ],
        ),
      ];
    }

    return [
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: AppButton(
              key: const Key('review-cancel'),
              label: AppStrings.cancel,
              ghost: true,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
          ),
          Expanded(
            child: AppButton(
              key: const Key('review-submit'),
              label: _editing ? AppStrings.save : AppStrings.reviewSubmit,
              loading: _busy,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      if (_editing)
        Align(
          child: TextButton(
            key: const Key('review-delete'),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: _busy
                ? null
                : () => setState(() {
                      _confirmingDelete = true;
                      _error = null;
                    }),
            child: const Text(AppStrings.deleteReview),
          ),
        ),
    ];
  }
}
