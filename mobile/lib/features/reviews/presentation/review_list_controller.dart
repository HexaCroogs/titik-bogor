import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../data/review_models.dart';
import '../data/review_repository.dart';

const _pageSize = 10;

class ReviewListState {
  const ReviewListState({
    required this.items,
    required this.total,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  factory ReviewListState.fromPage(ReviewPage page) {
    return ReviewListState(
      items: page.items,
      total: page.total,
      page: page.currentPage,
      hasMore: page.hasMore,
    );
  }

  final List<Review> items;
  final int total;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final bool loadMoreFailed;

  ReviewListState copyWith({bool? loadingMore, bool? loadMoreFailed}) {
    return ReviewListState(
      items: items,
      total: total,
      page: page,
      hasMore: hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }
}

/// The reviews of one cafe: the newest page first, more pages on demand.
/// Invalidate it after a review is written, edited or deleted.
class ReviewListController extends AsyncNotifier<ReviewListState> {
  ReviewListController(this.cafeId);

  final int cafeId;
  bool _disposed = false;

  @override
  Future<ReviewListState> build() async {
    _disposed = false;
    ref.onDispose(() => _disposed = true);

    final page = await ref.read(reviewRepositoryProvider).list(cafeId, perPage: _pageSize);

    return ReviewListState.fromPage(page);
  }

  Future<void> loadMore() async {
    final current = state.value;

    if (current == null || state.isLoading || !current.hasMore || current.loadingMore) return;

    final loading = current.copyWith(loadingMore: true, loadMoreFailed: false);
    state = AsyncData(loading);

    try {
      final page = await ref.read(reviewRepositoryProvider).list(
            cafeId,
            page: current.page + 1,
            perPage: _pageSize,
          );

      // The list was reloaded or the screen closed while this page was loading.
      if (_disposed || !identical(state.value, loading)) return;

      state = AsyncData(
        ReviewListState(
          items: [...current.items, ...page.items],
          total: page.total,
          page: page.currentPage,
          hasMore: page.hasMore,
        ),
      );
    } on ApiError {
      if (_disposed || !identical(state.value, loading)) return;

      state = AsyncData(current.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }
}

final reviewListProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewListController, ReviewListState, int>(ReviewListController.new);
