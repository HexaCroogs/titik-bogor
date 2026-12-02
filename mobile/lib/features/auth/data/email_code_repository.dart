import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'app_user.dart';

/// The calls behind "verify my email" and "forgot my password": both work with
/// a 6-digit code that the server sends by email.
class EmailCodeRepository {
  EmailCodeRepository(this._dio);

  final Dio _dio;

  /// Checks the code from the email. Returns the user, now verified.
  Future<AppUser> verifyEmail(String code) {
    return guardApi(() async {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/email/verify',
        data: {'code': code},
      );

      return AppUser.fromJson(response.data!['data'] as Map<String, dynamic>);
    });
  }

  /// Asks for a new verification code for the signed-in user.
  Future<void> resendVerification() {
    return guardApi(() async {
      await _dio.post<void>('/auth/email/resend');
    });
  }

  /// Emails a reset code to [email]. The answer is the same whether or not the
  /// address has an account, so the app never learns which ones do.
  Future<void> forgotPassword(String email) {
    return guardApi(() async {
      await _dio.post<void>('/auth/password/forgot', data: {'email': email});
    });
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) {
    return guardApi(() async {
      await _dio.post<void>(
        '/auth/password/reset',
        data: {'email': email, 'code': code, 'password': password},
      );
    });
  }
}

final emailCodeRepositoryProvider = Provider<EmailCodeRepository>((ref) {
  return EmailCodeRepository(ref.watch(dioProvider));
});
