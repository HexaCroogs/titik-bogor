import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'cafe_models.dart';

enum CafeSort { distance, rating, name }

class CafeRepository {
  CafeRepository(this._dio);

  final Dio _dio;

  Future<List<CafeCategory>> categories() {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>('/categories');

      return _items(response, CafeCategory.fromJson);
    });
  }

  /// Paginated list with search, filters and sorting. Only the values you pass
  /// are sent. Distance values need both [latitude] and [longitude].
  Future<CafePage> list({
    String? query,
    int? categoryId,
    double? minRating,
    double? latitude,
    double? longitude,
    int? maxDistanceM,
    CafeSort? sort,
    int page = 1,
    int perPage = 20,
  }) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cafes',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'category_id': ?categoryId,
          'min_rating': ?minRating,
          if (latitude != null && longitude != null) ...{'lat': latitude, 'lng': longitude},
          'max_distance_m': ?maxDistanceM,
          if (sort != null) 'sort': sort.name,
          'page': page,
          'per_page': perPage,
        },
      );

      return CafePage.fromJson(response.data!);
    });
  }

  /// The closest cafes to a point, nearest first.
  Future<List<Cafe>> nearby({
    required double latitude,
    required double longitude,
    int? radiusM,
  }) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cafes/nearby',
        queryParameters: {
          'lat': latitude,
          'lng': longitude,
          'radius_m': ?radiusM,
        },
      );

      return _items(response, Cafe.fromJson);
    });
  }

  /// Pins for the map. Takes the same search and filters as [list]. Pass [bbox]
  /// (see [boundingBox]) for the visible area only.
  Future<List<CafeMarker>> markers({
    String? bbox,
    int? categoryId,
    String? query,
    double? minRating,
    double? latitude,
    double? longitude,
    int? maxDistanceM,
  }) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cafes/map',
        queryParameters: {
          'bbox': ?bbox,
          'category_id': ?categoryId,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'min_rating': ?minRating,
          if (latitude != null && longitude != null) ...{'lat': latitude, 'lng': longitude},
          'max_distance_m': ?maxDistanceM,
        },
      );

      return _items(response, CafeMarker.fromJson);
    });
  }

  Future<CafeDetail> detail(int id, {double? latitude, double? longitude}) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cafes/$id',
        queryParameters: {
          if (latitude != null && longitude != null) ...{'lat': latitude, 'lng': longitude},
        },
      );

      return CafeDetail.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  /// The API's bbox format: west, south, east, north.
  static String boundingBox(double west, double south, double east, double north) {
    return '$west,$south,$east,$north';
  }

  List<T> _items<T>(
    Response<Map<String, dynamic>> response,
    T Function(Map<String, dynamic>) parse,
  ) {
    return (response.data!['data'] as List<dynamic>)
        .map((item) => parse(item as Map<String, dynamic>))
        .toList();
  }
}

final cafeRepositoryProvider = Provider<CafeRepository>((ref) {
  return CafeRepository(ref.watch(dioProvider));
});

/// The four categories. Fetched once and kept.
final categoriesProvider = FutureProvider<List<CafeCategory>>((ref) {
  return ref.watch(cafeRepositoryProvider).categories();
});
