import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/confetti_burst.dart';
import '../../../core/widgets/pop_circle.dart';
import '../../../core/widgets/star_rating.dart';
import '../../cafes/presentation/cafe_map_providers.dart';
import '../../gamification/data/gamification_models.dart';
import '../../location/data/location_service.dart';
import '../../reviews/presentation/review_sheet.dart';
import 'check_in_controller.dart';

/// The full-screen check-in: a spinner while the server decides, then the result.
/// [id] is null if the address was malformed.
class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key, required this.id});

  final int? id;

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final id = widget.id;
      if (mounted && id != null) ref.read(checkInControllerProvider.notifier).run(id);
    });
  }

  void _retry() {
    final id = widget.id;
    if (id != null) ref.read(checkInControllerProvider.notifier).run(id);
  }

  void _back() => context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final state = ref.watch(checkInControllerProvider);
    final cafeName = id == null ? '' : ref.watch(cafeDetailProvider(id)).value?.name ?? '';

    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: id == null
              ? _Result(
                  key: const ValueKey('not-found'),
                  look: _Look.error,
                  title: AppStrings.notFoundTitle,
                  body: AppStrings.notFoundBody,
                  actions: [_backButton()],
                )
              : switch (state) {
                  CheckInLocating() => const _Locating(key: ValueKey('locating')),
                  CheckInSuccess(:final result) => _Result(
                      key: const ValueKey('success'),
                      look: _Look.success,
                      label: AppStrings.checkInSuccessLabel,
                      title: AppStrings.checkInSuccessTitle(result.pointsAwarded),
                      body: AppStrings.checkInSuccessBody(result.cafeName, result.totalPoints),
                      confetti: true,
                      extras: [
                        for (final badge in result.newBadges) _NewBadgeCard(badge: badge),
                        if (result.rankAfter != null)
                          _RankCard(before: result.rankBefore, after: result.rankAfter!),
                        _ReviewPromptCard(cafeId: result.cafeId, cafeName: result.cafeName),
                      ],
                      actions: [
                        AppButton(
                          key: const Key('check-in-badges'),
                          label: AppStrings.seeBadges,
                          onPressed: () => context.go('/badges'),
                        ),
                        AppButton(
                          key: const Key('check-in-back'),
                          label: AppStrings.backToPlace,
                          ghost: true,
                          onPressed: _back,
                        ),
                      ],
                    ),
                  CheckInFailed(:final failure) => _failure(failure, cafeName),
                },
        ),
      ),
    );
  }

  Widget _backButton() {
    return AppButton(
      key: const Key('check-in-back'),
      label: AppStrings.backToPlace,
      onPressed: _back,
    );
  }

  Widget _failure(CheckInFailure failure, String cafeName) {
    final service = ref.read(locationServiceProvider);
    final name = cafeName.isEmpty ? '' : cafeName;

    final (look, title, body) = switch (failure.problem) {
      CheckInProblem.tooFar => (
          _Look.error,
          AppStrings.tooFarTitle,
          failure.distanceM != null && failure.radiusM != null
              ? AppStrings.tooFarBody(name, formatDistance(failure.distanceM!), failure.radiusM!)
              : AppStrings.tooFarBodyUnknown,
        ),
      CheckInProblem.alreadyToday => (
          _Look.already,
          AppStrings.alreadyTitle,
          AppStrings.alreadyBody(name),
        ),
      CheckInProblem.staleLocation => (_Look.error, AppStrings.staleTitle, AppStrings.staleBody),
      CheckInProblem.lowAccuracy => (_Look.error, AppStrings.weakGpsTitle, AppStrings.weakGpsBody),
      CheckInProblem.mockLocation => (_Look.error, AppStrings.mockTitle, AppStrings.mockBody),
      CheckInProblem.noPermission => (
          _Look.error,
          AppStrings.noLocationTitle,
          AppStrings.noPermissionBody,
        ),
      CheckInProblem.permissionBlocked => (
          _Look.error,
          AppStrings.noLocationTitle,
          AppStrings.blockedBody,
        ),
      CheckInProblem.locationOff => (
          _Look.error,
          AppStrings.noLocationTitle,
          AppStrings.locationOffBody,
        ),
      CheckInProblem.locationTimeout => (
          _Look.error,
          AppStrings.noLocationTitle,
          AppStrings.timeoutBody,
        ),
      CheckInProblem.notFound => (_Look.error, AppStrings.notFoundTitle, AppStrings.notFoundBody),
      CheckInProblem.rateLimited => (
          _Look.error,
          AppStrings.rateLimitTitle,
          AppStrings.rateLimitBody,
        ),
      CheckInProblem.emailNotVerified => (
          _Look.error,
          AppStrings.emailNotVerifiedTitle,
          AppStrings.emailNotVerifiedBody,
        ),
      CheckInProblem.offline => (_Look.error, AppStrings.offlineTitle, AppStrings.offlineBody),
      CheckInProblem.other => (
          _Look.error,
          AppStrings.checkInErrorTitle,
          AppStrings.checkInErrorBody,
        ),
    };

    // Trying again only helps when something could change.
    final canRetry = failure.problem != CheckInProblem.alreadyToday &&
        failure.problem != CheckInProblem.notFound &&
        failure.problem != CheckInProblem.emailNotVerified;

    return _Result(
      key: ValueKey('failed-${failure.problem.name}'),
      look: look,
      label: AppStrings.checkInFailedLabel,
      title: title,
      body: body,
      actions: [
        if (failure.problem == CheckInProblem.emailNotVerified)
          AppButton(
            key: const Key('check-in-verify'),
            label: AppStrings.verifyEmailButton,
            onPressed: () => context.push('/verify-email'),
          )
        else if (canRetry)
          AppButton(key: const Key('check-in-retry'), label: AppStrings.tryAgain, onPressed: _retry)
        else
          _backButton(),
        if (failure.problem == CheckInProblem.permissionBlocked)
          AppButton(
            key: const Key('check-in-settings'),
            label: AppStrings.openSettings,
            ghost: true,
            onPressed: () => service.openAppSettings(),
          ),
        if (failure.problem == CheckInProblem.locationOff)
          AppButton(
            key: const Key('check-in-settings'),
            label: AppStrings.turnOnLocation,
            ghost: true,
            onPressed: () => service.openLocationSettings(),
          ),
        AppButton(
          key: const Key('check-in-elsewhere'),
          label: AppStrings.findOtherPlace,
          ghost: true,
          onPressed: () => context.go('/'),
        ),
      ],
    );
  }
}

/// While the position is read and the server decides (design: "Memverifikasi lokasi...").
class _Locating extends StatelessWidget {
  const _Locating({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 24,
          children: [
            const SizedBox(
              width: 72,
              height: 72,
              child: CircularProgressIndicator(
                strokeWidth: 6,
                color: AppColors.rust,
                backgroundColor: AppColors.line,
              ),
            ),
            Column(
              spacing: 6,
              children: [
                Text(AppStrings.verifying.toUpperCase(), style: textTheme.labelSmall),
                Text(
                  AppStrings.verifyingTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall,
                ),
                Text(
                  AppStrings.verifyingBody,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _Look { success, error, already }

/// The result screen (design: the big circle, the title, the explanation).
class _Result extends StatelessWidget {
  const _Result({
    super.key,
    required this.look,
    required this.title,
    required this.body,
    required this.actions,
    this.label,
    this.confetti = false,
    this.extras = const [],
  });

  final _Look look;
  final String? label;
  final String title;
  final String body;
  final List<Widget> actions;
  final bool confetti;

  /// Cards under the explanation (new badges, rank change).
  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final (glyph, accent, tint) = switch (look) {
      _Look.success => ('\u2713', AppColors.green, const Color(0x244E7A51)),
      _Look.already => ('\u2713', const Color(0xFFCF9522), const Color(0x33D89A3F)),
      _Look.error => ('!', AppColors.red, const Color(0x1FA8321A)),
    };

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 20,
                            children: [
                              Center(
                                child: PopCircle(
                                  tint: tint,
                                  child: Text(
                                    glyph,
                                    style: TextStyle(
                                      fontSize: 44,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ),
                              Column(
                                spacing: 8,
                                children: [
                                  if (label != null)
                                    Text(
                                      label!.toUpperCase(),
                                      style: textTheme.labelSmall?.copyWith(color: accent),
                                    ),
                                  Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    style: textTheme.headlineSmall,
                                  ),
                                  Text(
                                    body,
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                                  ),
                                ],
                              ),
                              if (extras.isNotEmpty) Column(spacing: 10, children: extras),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(spacing: 8, children: actions),
            ),
          ],
        ),
        if (confetti) const Positioned.fill(child: ConfettiBurst(key: Key('confetti'))),
      ],
    );
  }
}

/// "Badge baru: Penikmat Kopi" (design: the card under the success message).
class _NewBadgeCard extends StatelessWidget {
  const _NewBadgeCard({required this.badge});

  final BadgeSummary badge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('new-badge-${badge.code}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Color(0x33D89A3F), shape: BoxShape.circle),
              child: Text(badge.icon, style: const TextStyle(fontSize: 22)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.newBadge(badge.name),
                    style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                  ),
                  Text(badge.description, style: textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Peringkat kamu  #42 -> #39".
class _RankCard extends StatelessWidget {
  const _RankCard({required this.before, required this.after});

  final int? before;
  final int after;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final moved = before != null && before != after;

    return Card(
      key: const Key('rank-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(AppStrings.yourRank, style: textTheme.bodySmall),
            Text(
              moved ? '#$before \u2192 #$after' : '#$after',
              style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Bagaimana kesanmu di ...?" with five stars: one tap opens the review form with
/// that rating. Only shown to someone who can review this cafe and has not yet.
class _ReviewPromptCard extends ConsumerWidget {
  const _ReviewPromptCard({required this.cafeId, required this.cafeName});

  final int cafeId;
  final String cafeName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final access = ref.watch(cafeDetailProvider(cafeId)).value?.review;
    final visible = access != null && access.canReview && access.myReview == null;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      alignment: Alignment.topCenter,
      child: visible
          ? Card(
              key: const Key('review-prompt'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  spacing: 2,
                  children: [
                    Text(
                      AppStrings.reviewPromptTitle(cafeName),
                      textAlign: TextAlign.center,
                      style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                    ),
                    Text(AppStrings.reviewPromptBody, style: textTheme.bodySmall),
                    StarPicker(
                      rating: 0,
                      keyPrefix: 'prompt-star',
                      onChanged: (rating) => showReviewSheet(
                        context,
                        cafeId: cafeId,
                        cafeName: cafeName,
                        initialRating: rating,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
