import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'route_models.dart';

class RouteRepository {
  RouteRepository(this._dio);

  final Dio _dio;

  /// The route from a start position to a cafe, calculated by our backend.
  Future<RouteData> route({
    required int cafeId,
    required double latitude,
    required double longitude,
    required RouteMode mode,
  }) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cafes/$cafeId/route',
        queryParameters: {'lat': latitude, 'lng': longitude, 'mode': mode.name},
      );

      return RouteData.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }
}

final routeRepositoryProvider = Provider<RouteRepository>((ref) {
  return RouteRepository(ref.watch(dioProvider));
});
