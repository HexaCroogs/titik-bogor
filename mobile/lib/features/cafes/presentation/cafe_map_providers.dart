import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../location/data/location_service.dart';
import '../../location/presentation/location_controller.dart';
import '../data/cafe_models.dart';
import '../data/cafe_repository.dart';
import 'explore_filters.dart';

UserLocation? _pointOf(LocationState state) {
  return state is LocationReady ? state.location : null;
}

/// The pins for the map, using the same search and filters as the list.
final cafeMarkersProvider = FutureProvider<List<CafeMarker>>((ref) {
  final filters = ref.watch(exploreFiltersProvider);
  final point = ref.watch(locationControllerProvider.select(_pointOf));

  return ref.watch(cafeRepositoryProvider).markers(
        categoryId: filters.categoryId,
        query: filters.query,
        minRating: filters.minRating,
        latitude: point?.latitude,
        longitude: point?.longitude,
        maxDistanceM: point == null ? null : filters.maxDistanceM,
      );
});

/// One cafe's details, with the distance when the position is known.
final cafeDetailProvider = FutureProvider.autoDispose.family<CafeDetail, int>((ref, id) {
  final point = ref.watch(locationControllerProvider.select(_pointOf));

  return ref.watch(cafeRepositoryProvider).detail(
        id,
        latitude: point?.latitude,
        longitude: point?.longitude,
      );
});
