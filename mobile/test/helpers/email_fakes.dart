import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/data/email_code_repository.dart';

/// A user whose email is not verified yet.
const unverifiedUser = AppUser(
  id: 1,
  name: 'Test User',
  username: 'test_user',
  email: 'test@example.com',
  role: 'user',
  totalPoints: 0,
  totalCheckins: 0,
  emailVerified: false,
);

/// The same user once the code was accepted.
const verifiedUser = AppUser(
  id: 1,
  name: 'Test User',
  username: 'test_user',
  email: 'test@example.com',
  role: 'user',
  totalPoints: 0,
  totalCheckins: 0,
);

ApiError invalidCode() => const ApiError(
      message: 'Kode salah atau sudah kedaluwarsa.',
      code: 'INVALID_CODE',
      statusCode: 422,
    );

ApiError cooldown() => const ApiError(
      message: 'Tunggu sebentar sebelum meminta kode baru.',
      code: 'CODE_COOLDOWN',
      statusCode: 429,
    );

/// Records what the app sends and answers with what the test says.
class FakeEmailCodeRepository extends Fake implements EmailCodeRepository {
  FakeEmailCodeRepository({this.verifyError, this.resendError, this.resetError});

  final ApiError? verifyError;
  final ApiError? resendError;
  final ApiError? resetError;

  final List<String> verifiedCodes = [];
  int resendCalls = 0;
  final List<String> forgotEmails = [];
  final List<({String email, String code, String password})> resets = [];

  @override
  Future<AppUser> verifyEmail(String code) async {
    verifiedCodes.add(code);
    if (verifyError != null) throw verifyError!;
    return verifiedUser;
  }

  @override
  Future<void> resendVerification() async {
    resendCalls++;
    if (resendError != null) throw resendError!;
  }

  @override
  Future<void> forgotPassword(String email) async {
    forgotEmails.add(email);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    resets.add((email: email, code: code, password: password));
    if (resetError != null) throw resetError!;
  }
}
