import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../location/data/location_service.dart';
import 'check_in_models.dart';

class CheckInRepository {
  CheckInRepository(this._dio);

  final Dio _dio;

  /// Sends the position to the server, which decides whether the check-in
  /// counts. The app never decides this itself.
  Future<CheckInResult> checkIn(int cafeId, UserLocation location) {
    return guardApi(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/cafes/$cafeId/check-ins',
        data: {
          'lat': location.latitude,
          'lng': location.longitude,
          'accuracy': location.accuracyMeters,
          'captured_at': location.capturedAt.toUtc().toIso8601String(),
          'is_mock': location.isMocked,
        },
      );

      return CheckInResult.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  /// The signed-in user's check-ins, newest first.
  Future<CheckInPage> history({int page = 1, int perPage = 20}) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/me/check-ins',
        queryParameters: {'page': page, 'per_page': perPage},
      );

      return CheckInPage.fromJson(response.data!);
    });
  }
}

final checkInRepositoryProvider = Provider<CheckInRepository>((ref) {
  return CheckInRepository(ref.watch(dioProvider));
});
