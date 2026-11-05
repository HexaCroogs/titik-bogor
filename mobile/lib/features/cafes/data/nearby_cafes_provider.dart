import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../location/presentation/location_controller.dart';
import 'cafe_models.dart';
import 'cafe_repository.dart';

/// Cafes within 3 km of the user. Empty until the user's location is known.
final nearbyCafesProvider = FutureProvider<List<Cafe>>((ref) async {
  final location = ref.watch(locationControllerProvider);

  if (location is! LocationReady) return const <Cafe>[];

  return ref.watch(cafeRepositoryProvider).nearby(
        latitude: location.location.latitude,
        longitude: location.location.longitude,
        radiusM: 3000,
      );
});
