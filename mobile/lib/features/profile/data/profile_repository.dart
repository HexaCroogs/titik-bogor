import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../auth/data/app_user.dart';

class ProfileRepository {
  ProfileRepository(this._dio);

  final Dio _dio;

  Future<AppUser> updateProfile({required String name, required String username}) {
    return guardApi(() async {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/me',
        data: {'name': name, 'username': username},
      );
      return AppUser.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await guardApi(
      () => _dio.put<void>(
        '/me/password',
        data: {'current_password': currentPassword, 'password': newPassword},
      ),
    );
  }

  Future<void> deleteAccount({required String password}) async {
    await guardApi(() => _dio.delete<void>('/me', data: {'password': password}));
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(dioProvider));
});
