import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/token_storage.dart';
import 'app_user.dart';

class AuthRepository {
  AuthRepository(this._dio, this._tokens);

  final Dio _dio;
  final TokenStorage _tokens;

  static const _deviceName = 'mobile';

  /// Step one of signing up: the server checks the details and emails a 6-digit code.
  /// No account exists yet; see [confirmRegistration].
  Future<void> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) {
    return guardApi(() async {
      await _dio.post<void>(
        '/auth/register',
        data: {
          'name': name,
          'username': username,
          'email': email,
          'password': password,
          'device_name': _deviceName,
        },
      );
    });
  }

  /// Step two: the code from the email makes the account and signs the user in.
  Future<AppUser> confirmRegistration({required String email, required String code}) {
    return _authenticate('/auth/register/confirm', {'email': email, 'code': code});
  }

  /// Emails a new code for a sign-up that is waiting for one.
  Future<void> resendRegistrationCode(String email) {
    return guardApi(() async {
      await _dio.post<void>('/auth/register/resend', data: {'email': email});
    });
  }

  Future<AppUser> login({required String email, required String password}) {
    return _authenticate('/auth/login', {'email': email, 'password': password});
  }

  /// Loads the signed-in user. Set [handleExpiryLocally] when the caller
  /// deals with an expired token itself (the interceptor then stays out).
  Future<AppUser> fetchMe({bool handleExpiryLocally = false}) {
    return guardApi(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/me',
        options: Options(extra: {'handleExpiryLocally': handleExpiryLocally}),
      );
      return AppUser.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  Future<void> logout() async {
    try {
      await guardApi(
        () => _dio.post<void>(
          '/auth/logout',
          options: Options(extra: {'handleExpiryLocally': true}),
        ),
      );
    } on ApiError {
      // Ignored on purpose: we sign out locally even if the server is unreachable.
    } finally {
      await _tokens.clear();
    }
  }

  Future<AppUser> _authenticate(String path, Map<String, dynamic> body) {
    return guardApi(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: {...body, 'device_name': _deviceName},
      );
      final data = response.data!['data'] as Map<String, dynamic>;

      await _tokens.write(data['token'] as String);

      return AppUser.fromJson(data['user'] as Map<String, dynamic>);
    });
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider), ref.watch(tokenStorageProvider));
});
