import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the user has chosen on the explore screen.
class ExploreFilters {
  const ExploreFilters({
    this.query = '',
    this.categoryId,
    this.maxDistanceM,
    this.minRating,
  });

  final String query;
  final int? categoryId;
  final int? maxDistanceM;

  /// Only places with an average rating of at least this. Places nobody has
  /// reviewed yet have no rating, so they are left out.
  final double? minRating;

  /// Whether the filter sheet has something switched on (the search and the
  /// category chips show their own state).
  bool get hasLimits => maxDistanceM != null || minRating != null;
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
      minRating: state.minRating,
    );
  }

  void setCategory(int? categoryId) {
    if (categoryId == state.categoryId) return;

    state = ExploreFilters(
      query: state.query,
      categoryId: categoryId,
      maxDistanceM: state.maxDistanceM,
      minRating: state.minRating,
    );
  }

  void setMaxDistance(int? meters) {
    if (meters == state.maxDistanceM) return;

    state = ExploreFilters(
      query: state.query,
      categoryId: state.categoryId,
      maxDistanceM: meters,
      minRating: state.minRating,
    );
  }

  void setMinRating(double? rating) {
    if (rating == state.minRating) return;

    state = ExploreFilters(
      query: state.query,
      categoryId: state.categoryId,
      maxDistanceM: state.maxDistanceM,
      minRating: rating,
    );
  }

  /// Sets both limits of the filter sheet at once, so the list loads only once.
  void setLimits({int? maxDistanceM, double? minRating}) {
    if (maxDistanceM == state.maxDistanceM && minRating == state.minRating) return;

    state = ExploreFilters(
      query: state.query,
      categoryId: state.categoryId,
      maxDistanceM: maxDistanceM,
      minRating: minRating,
    );
  }
}

final exploreFiltersProvider = NotifierProvider<ExploreFiltersController, ExploreFilters>(
  ExploreFiltersController.new,
);
