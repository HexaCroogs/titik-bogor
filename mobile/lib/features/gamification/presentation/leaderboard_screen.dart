import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/count_up.dart';
import '../../../core/widgets/main_header.dart';
import '../../../core/widgets/rise_in.dart';
import '../../../core/widgets/screen_heading.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/gamification_models.dart';
import '../data/gamification_repository.dart';

/// The "Peringkat" tab: the top players, and where you stand.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: MainHeader(
        initials: user?.initials ?? '?',
        onProfile: () => context.go('/profile'),
      ),
      body: ref.watch(leaderboardProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _LoadError(
              message: AppStrings.leaderboardLoadError,
              onRetry: () => ref.invalidate(leaderboardProvider),
            ),
            data: (board) => _Board(board: board, myPoints: user?.totalPoints ?? 0),
          ),
    );
  }
}

class _Board extends ConsumerWidget {
  const _Board({required this.board, required this.myPoints});

  final Leaderboard board;
  final int myPoints;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(leaderboardProvider);

    try {
      await ref.read(leaderboardProvider.future);
    } on Exception {
      // The screen shows the error itself.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final podium = board.entries.take(3).toList();
    final rest = board.entries.skip(3).toList();

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              key: const Key('leaderboard-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    const ScreenHeading(
                      eyebrow: AppStrings.leaderboardEyebrow,
                      title: AppStrings.leaderboardTitle,
                      subtitle: AppStrings.leaderboardSubtitle,
                    ),
                    if (board.entries.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          AppStrings.leaderboardEmpty,
                          key: const Key('leaderboard-empty'),
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                        ),
                      )
                    else ...[
                      RiseIn(
                        key: const ValueKey('rise-podium'),
                        index: 0,
                        child: _Podium(entries: podium),
                      ),
                      for (final (index, entry) in rest.indexed)
                        RiseIn(
                          key: ValueKey('rise-row-${entry.rank}'),
                          index: index + 1 > 10 ? 10 : index + 1,
                          child: _RankRow(entry: entry),
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        _MyPosition(board: board, myPoints: myPoints),
      ],
    );
  }
}

String _letter(String username) {
  return username.isEmpty ? '?' : String.fromCharCode(username.runes.first).toUpperCase();
}

/// The top three: second place, first place (raised), third place.
class _Podium extends StatelessWidget {
  const _Podium({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    final first = entries[0];
    final second = entries.length > 1 ? entries[1] : null;
    final third = entries.length > 2 ? entries[2] : null;

    return Row(
      key: const Key('podium'),
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        Expanded(child: second == null ? const SizedBox.shrink() : _PodiumCard(entry: second)),
        Expanded(child: _PodiumCard(entry: first, winner: true)),
        Expanded(child: third == null ? const SizedBox.shrink() : _PodiumCard(entry: third)),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({required this.entry, this.winner = false});

  final LeaderboardEntry entry;
  final bool winner;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('podium-${entry.rank}'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: winner ? AppColors.rust : AppColors.line),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(8, 12, 8, winner ? 30 : 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            AppAvatar(initials: _letter(entry.username), size: 44),
            Text(
              '@${entry.username}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
            CountUp(
              value: entry.totalPoints,
              style: const TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            Text('#${entry.rank}', style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Fourth place and below. Your own row is tinted.
class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('row-${entry.rank}'),
      color: entry.isMe ? AppColors.rust.withValues(alpha: 0.08) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: entry.isMe ? AppColors.rust : AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 24,
              child: Text('${entry.rank}', style: textTheme.bodySmall),
            ),
            AppAvatar(initials: _letter(entry.username)),
            Expanded(
              child: Text(
                '@${entry.username}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
              ),
            ),
            Text(
              '${entry.totalPoints}',
              style: const TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Posisi kamu": pinned under the list, so it is always visible.
class _MyPosition extends StatelessWidget {
  const _MyPosition({required this.board, required this.myPoints});

  final Leaderboard board;
  final int myPoints;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final me = board.me;

    final String subtitle;
    if (me == null) {
      subtitle = AppStrings.notRankedYet;
    } else if (me.rank > board.size) {
      subtitle = AppStrings.ranksToTop(me.rank - board.size, board.size);
    } else {
      subtitle = AppStrings.inTop(board.size);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Card(
        key: const Key('my-position'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.rust),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.rust, shape: BoxShape.circle),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: FittedBox(
                    child: Text(
                      me == null ? '\u2013' : '#${me.rank}',
                      style: const TextStyle(
                        fontFamily: 'Fraunces',
                        fontWeight: FontWeight.w600,
                        color: AppColors.card,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.yourPosition,
                      style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                    ),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              CountUp(
                value: me?.totalPoints ?? myPoints,
                style: const TextStyle(
                  fontFamily: 'Fraunces',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.red),
            ),
            AppButton(key: const Key('retry'), label: AppStrings.tryAgain, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
