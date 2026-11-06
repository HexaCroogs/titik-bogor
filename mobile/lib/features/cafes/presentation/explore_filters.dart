import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the user has chosen on the explore screen.
class ExploreFilters {
  const ExploreFilters({this.query = '', this.categoryId, this.maxDistanceM});

  final String query;
  final int? categoryId;
  final int? maxDistanceM;
}

class ExploreFiltersController extends Notifier<ExploreFilters> {
  @override
  ExploreFilters build() => const ExploreFilters();

  void setQuery(String query) {
    if (query == state.query) return;

    state = ExploreFilters(
      query: query,
      categoryId: state.categoryId,
      maxDistanceM: state.maxDistanceM,
    );
  }

  void setCategory(int? categoryId) {
    if (categoryId == state.categoryId) return;

    state = ExploreFilters(
      query: state.query,
      categoryId: categoryId,
      maxDistanceM: state.maxDistanceM,
    );
  }

  void setMaxDistance(int? meters) {
    if (meters == state.maxDistanceM) return;

    state = ExploreFilters(
      query: state.query,
      categoryId: state.categoryId,
      maxDistanceM: meters,
    );
  }
}

final exploreFiltersProvider = NotifierProvider<ExploreFiltersController, ExploreFilters>(
  ExploreFiltersController.new,
);
