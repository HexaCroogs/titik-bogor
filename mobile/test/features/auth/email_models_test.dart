import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/presentation/code_input.dart';
import 'package:titik_bogor/features/checkins/presentation/check_in_controller.dart';

Map<String, dynamic> userJson({Object? emailVerified = 'absent'}) {
  return {
    'id': 1,
    'name': 'Test User',
    'username': 'test_user',
    'email': 'test@example.com',
    'role': 'user',
    'total_points': 0,
    'total_checkins': 0,
    if (emailVerified != 'absent') 'email_verified': emailVerified,
  };
}

void main() {
  group('AppUser.emailVerified', () {
    test('follows the server', () {
      expect(AppUser.fromJson(userJson(emailVerified: false)).emailVerified, isFalse);
      expect(AppUser.fromJson(userJson(emailVerified: true)).emailVerified, isTrue);
    });

    test('is true when an older server does not say', () {
      expect(AppUser.fromJson(userJson()).emailVerified, isTrue);
    });
  });

  group('the code field', () {
    test('accepts six digits, with or without spaces', () {
      expect(codeField('123456'), isNull);
      expect(codeField(' 123 456 '), isNull);
      expect(cleanCode(' 123 456 '), '123456');
    });

    test('refuses anything else', () {
      expect(codeField(null), isNotNull);
      expect(codeField(''), isNotNull);
      expect(codeField('12345'), isNotNull);
      expect(codeField('1234567'), isNotNull);
      expect(codeField('12345a'), isNotNull);
    });
  });

  test('the server refusing an unverified email becomes its own check-in problem', () {
    const error = ApiError(
      message: 'Verifikasi emailmu dulu.',
      code: 'EMAIL_NOT_VERIFIED',
      statusCode: 403,
    );

    expect(CheckInFailure.fromApi(error).problem, CheckInProblem.emailNotVerified);
  });
}
