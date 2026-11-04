import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';

const testUser = AppUser(
  id: 1,
  name: 'Test User',
  username: 'test_user',
  email: 'test@example.com',
  role: 'user',
  totalPoints: 0,
  totalCheckins: 0,
);

/// Token storage that lives in memory, so tests never touch the platform.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async {
    token = value;
  }

  @override
  Future<void> clear() async {
    token = null;
  }
}

class FakeAuthRepository extends Fake implements AuthRepository {
  FakeAuthRepository({this.meError, this.loginError, this.registerError});

  final ApiError? meError;
  final ApiError? loginError;
  final ApiError? registerError;

  @override
  Future<AppUser> fetchMe({bool handleExpiryLocally = false}) async {
    if (meError != null) throw meError!;
    return testUser;
  }

  @override
  Future<AppUser> login({required String email, required String password}) async {
    if (loginError != null) throw loginError!;
    return testUser;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    if (registerError != null) throw registerError!;
    return testUser;
  }

  @override
  Future<void> logout() async {}
}
