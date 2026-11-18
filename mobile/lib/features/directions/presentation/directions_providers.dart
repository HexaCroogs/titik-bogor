import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/route_models.dart';
import '../data/route_repository.dart';

/// Which route to fetch: the cafe, how to travel, and where from.
typedef RouteKey = ({int cafeId, RouteMode mode, double latitude, double longitude});

final routeProvider = FutureProvider.autoDispose.family<RouteData, RouteKey>((ref, key) {
  return ref.watch(routeRepositoryProvider).route(
        cafeId: key.cafeId,
        latitude: key.latitude,
        longitude: key.longitude,
        mode: key.mode,
      );
});
