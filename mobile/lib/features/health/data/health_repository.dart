import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class HealthRepository {
  HealthRepository(this._dio);

  final Dio _dio;

  /// Returns the API status string, e.g. "ok".
  Future<String> fetchStatus() async {
    final response = await _dio.get<Map<String, dynamic>>('/health');
    final data = response.data?['data'] as Map<String, dynamic>?;
    return data?['status'] as String? ?? 'unknown';
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(dioProvider));
});

final healthStatusProvider = FutureProvider<String>((ref) {
  return ref.watch(healthRepositoryProvider).fetchStatus();
});