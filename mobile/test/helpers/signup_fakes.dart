import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';

import 'fakes.dart';

/// The two steps of signing up. [register] (inherited) is step one and answers with nothing
/// that matters; this adds the code step, and records what the app sent.
class FakeSignUpAuthRepository extends FakeAuthRepository {
  FakeSignUpAuthRepository({super.registerError, super.user, this.confirmError, this.resendError});

  final ApiError? confirmError;
  final ApiError? resendError;

  final List<({String email, String code})> confirmed = [];
  final List<String> resentTo = [];

  @override
  Future<AppUser> confirmRegistration({required String email, required String code}) async {
    confirmed.add((email: email, code: code));
    if (confirmError != null) throw confirmError!;
    return user;
  }

  @override
  Future<void> resendRegistrationCode(String email) async {
    resentTo.add(email);
    if (resendError != null) throw resendError!;
  }
}
