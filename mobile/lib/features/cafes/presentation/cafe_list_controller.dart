import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../location/data/location_service.dart';
import '../../location/presentation/location_controller.dart';
import '../data/cafe_models.dart';
import '../data/cafe_repository.dart';
import 'explore_filters.dart';

const _pageSize = 20;

class CafeListState {
  const CafeListState({
    required this.items,
    required this.total,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  factory CafeListState.fromPage(CafePage page) {
    return CafeListState(
      items: page.items,
      total: page.total,
      page: page.currentPage,
      hasMore: page.hasMore,
    );
  }

  final List<Cafe> items;
  final int total;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;

  CafeListState copyWith({bool? loadingMore, String? loadMoreError}) {
    return CafeListState(
      items: items,
      total: total,
      page: page,
      hasMore: hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: loadMoreError,
    );
  }
}

UserLocation? _pointOf(LocationState state) {
  return state is LocationReady ? state.location : null;
}

/// The cafes shown on the explore screen. It starts over whenever the search,
/// the filters or the user's position change, and loads more pages on demand.
class CafeListController extends AsyncNotifier<CafeListState> {
  @override
  Future<CafeListState> build() async {
    final filters = ref.watch(exploreFiltersProvider);
    final point = ref.watch(locationControllerProvider.select(_pointOf));

    return CafeListState.fromPage(await _fetch(1, filters, point));
  }

  Future<void> loadMore() async {
    final current = state.value;

    if (current == null || state.isLoading || !current.hasMore || current.loadingMore) {
      return;
    }

    final filters = ref.read(exploreFiltersProvider);
    final point = _pointOf(ref.read(locationControllerProvider));

    state = AsyncData(current.copyWith(loadingMore: true));

    try {
      final page = await _fetch(current.page + 1, filters, point);

      // The search or filters changed while this page was loading: drop it.
      if (!identical(filters, ref.read(exploreFiltersProvider))) return;

      state = AsyncData(
        CafeListState(
          items: [...current.items, ...page.items],
          total: page.total,
          page: page.currentPage,
          hasMore: page.hasMore,
        ),
      );
    } on ApiError catch (e) {
      state = AsyncData(current.copyWith(loadingMore: false, loadMoreError: e.message));
    }
  }

  Future<CafePage> _fetch(int page, ExploreFilters filters, UserLocation? point) {
    return ref.read(cafeRepositoryProvider).list(
          query: filters.query,
          categoryId: filters.categoryId,
          minRating: filters.minRating,
          latitude: point?.latitude,
          longitude: point?.longitude,
          maxDistanceM: point == null ? null : filters.maxDistanceM,
          sort: point == null ? CafeSort.name : CafeSort.distance,
          page: page,
          perPage: _pageSize,
        );
  }
}

final cafeListControllerProvider = AsyncNotifierProvider<CafeListController, CafeListState>(
  CafeListController.new,
);
