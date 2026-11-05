import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/profile/data/profile_repository.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';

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

class FakeProfileRepository extends Fake implements ProfileRepository {
  FakeProfileRepository({this.updateError, this.passwordError, this.deleteError});

  final ApiError? updateError;
  final ApiError? passwordError;
  final ApiError? deleteError;

  @override
  Future<AppUser> updateProfile({required String name, required String username}) async {
    if (updateError != null) throw updateError!;
    return AppUser(
      id: 1,
      name: name,
      username: username.toLowerCase(),
      email: 'test@example.com',
      role: 'user',
      totalPoints: 0,
      totalCheckins: 0,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (passwordError != null) throw passwordError!;
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    if (deleteError != null) throw deleteError!;
  }
}

class InMemoryOnboardingStorage implements OnboardingStorage {
  InMemoryOnboardingStorage({this.seen = false});

  bool seen;

  @override
  Future<bool> isSeen() async => seen;

  @override
  Future<void> markSeen() async {
    seen = true;
  }
}

final bogorLocation = UserLocation(
  latitude: -6.5950,
  longitude: 106.7942,
  accuracyMeters: 12,
  capturedAt: DateTime(2026, 11, 5, 10),
);

class FakeLocationService implements LocationService {
  FakeLocationService({
    this.currentStatus = LocationStatus.granted,
    this.requestResult,
    this.failure,
  });

  LocationStatus currentStatus;

  /// What the permission prompt returns; defaults to [currentStatus].
  LocationStatus? requestResult;
  LocationException? failure;
  int requestCalls = 0;
  int readCalls = 0;

  @override
  Future<LocationStatus> status() async => currentStatus;

  @override
  Future<LocationStatus> requestPermission() async {
    requestCalls++;
    return requestResult ?? currentStatus;
  }

  @override
  Future<UserLocation> currentLocation() async {
    readCalls++;
    if (failure != null) throw failure!;
    return bogorLocation;
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}
