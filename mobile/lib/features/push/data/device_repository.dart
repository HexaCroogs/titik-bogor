import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';

/// Tells the server which phones to send pushes to.
class DeviceRepository {
  DeviceRepository(this._dio);

  final Dio _dio;

  /// Saves this phone for the signed-in user. Safe to call again with the same token.
  Future<void> register(String token) {
    return guardApi(() async {
      await _dio.post<void>(
        '/me/devices',
        data: {
          'token': token,
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        },
      );
    });
  }

  /// Stops sending pushes to this phone.
  Future<void> unregister(String token) {
    return guardApi(() async {
      await _dio.delete<void>('/me/devices', data: {'token': token});
    });
  }
}

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  return DeviceRepository(ref.watch(dioProvider));
});
