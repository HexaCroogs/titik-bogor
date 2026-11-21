import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../data/check_in_models.dart';
import '../data/check_in_repository.dart';

class CheckInHistoryState {
  const CheckInHistoryState({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<CheckInEntry> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;

  CheckInHistoryState copyWith({bool? loadingMore, String? loadMoreError}) {
    return CheckInHistoryState(
      items: items,
      page: page,
      hasMore: hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: loadMoreError,
    );
  }
}

/// The user's check-in history. Kept while the app runs, and refreshed after a check-in.
class CheckInHistoryController extends AsyncNotifier<CheckInHistoryState> {
  @override
  Future<CheckInHistoryState> build() async {
    final page = await ref.read(checkInRepositoryProvider).history();

    return CheckInHistoryState(items: page.items, page: page.currentPage, hasMore: page.hasMore);
  }

  Future<void> loadMore() async {
    final current = state.value;

    if (current == null || !current.hasMore || current.loadingMore) return;

    state = AsyncData(current.copyWith(loadingMore: true));

    try {
      final page = await ref.read(checkInRepositoryProvider).history(page: current.page + 1);

      state = AsyncData(
        CheckInHistoryState(
          items: [...current.items, ...page.items],
          page: page.currentPage,
          hasMore: page.hasMore,
        ),
      );
    } on ApiError catch (e) {
      state = AsyncData(current.copyWith(loadingMore: false, loadMoreError: e.message));
    }
  }
}

final checkInHistoryProvider = AsyncNotifierProvider<CheckInHistoryController, CheckInHistoryState>(
  CheckInHistoryController.new,
);

/// The "Histori" tab on the profile.
class CheckInHistoryList extends ConsumerWidget {
  const CheckInHistoryList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return ref.watch(checkInHistoryProvider).when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Column(
            spacing: 12,
            children: [
              Text(
                AppStrings.loadError,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
              ),
              AppButton(
                key: const Key('history-retry'),
                label: AppStrings.tryAgain,
                onPressed: () => ref.invalidate(checkInHistoryProvider),
              ),
            ],
          ),
          data: (history) {
            if (history.items.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  AppStrings.historyEmpty,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final entry in history.items) _HistoryRow(entry: entry),
                if (history.loadMoreError != null)
                  Text(
                    history.loadMoreError!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(color: AppColors.red),
                  ),
                if (history.hasMore)
                  AppButton(
                    key: const Key('history-more'),
                    label: AppStrings.loadMore,
                    ghost: true,
                    loading: history.loadingMore,
                    onPressed: () => ref.read(checkInHistoryProvider.notifier).loadMore(),
                  ),
              ],
            );
          },
        );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry});

  final CheckInEntry entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: ValueKey('history-${entry.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    entry.cafeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(color: AppColors.ink),
                  ),
                  Text(formatCheckInDay(entry.checkInDate), style: textTheme.bodySmall),
                ],
              ),
            ),
            Text(
              AppStrings.checkInPoints(entry.pointsAwarded),
              style: const TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.rust,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
