import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/profile/data/profile_repository.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:latlong2/latlong.dart';
import 'package:titik_bogor/features/directions/data/route_models.dart';
import 'package:titik_bogor/features/directions/data/route_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_models.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'dart:async';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';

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
  FakeAuthRepository({this.meError, this.loginError, this.registerError, this.user = testUser});

  final ApiError? meError;
  final ApiError? loginError;
  final ApiError? registerError;

  /// The user every successful call returns.
  final AppUser user;

  /// How many times the user was loaded from the server.
  int meCalls = 0;

  @override
  Future<AppUser> fetchMe({bool handleExpiryLocally = false}) async {
    meCalls++;
    if (meError != null) throw meError!;
    return user;
  }

  @override
  Future<AppUser> login({required String email, required String password}) async {
    if (loginError != null) throw loginError!;
    return user;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    if (registerError != null) throw registerError!;
    return user;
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
  bool? lastAllowCached;

  final _serviceChanges = StreamController<bool>.broadcast();
  final _positions = StreamController<UserLocation>.broadcast();

  /// Simulates the user switching the phone's location on or off.
  void emitServiceChange(bool enabled) => _serviceChanges.add(enabled);

  /// Simulates a new position coming from the phone's GPS while following a route.
  void emitPosition(UserLocation position) => _positions.add(position);

  @override
  Future<LocationStatus> status() async => currentStatus;

  @override
  Future<LocationStatus> requestPermission() async {
    requestCalls++;
    return requestResult ?? currentStatus;
  }

  @override
  Future<UserLocation> currentLocation({bool allowCached = false}) async {
    readCalls++;
    lastAllowCached = allowCached;
    if (failure != null) throw failure!;
    return bogorLocation;
  }

  @override
  Stream<bool> serviceEnabledChanges() => _serviceChanges.stream;

  @override
  Stream<UserLocation> positionStream({int distanceFilterM = 5}) => _positions.stream;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

/// A position fix at the given coordinates.
UserLocation fixAt(double latitude, double longitude, {double accuracy = 5}) {
  return UserLocation(
    latitude: latitude,
    longitude: longitude,
    accuracyMeters: accuracy,
    capturedAt: DateTime(2026, 11, 9, 10),
  );
}

const defaultCategories = [
  CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
  CafeCategory(id: 2, name: 'Warkop', slug: 'warkop'),
  CafeCategory(id: 3, name: 'Warmindo', slug: 'warmindo'),
  CafeCategory(id: 4, name: 'Lainnya', slug: 'lainnya'),
];

Cafe makeCafe(
  int id, {
  String? name,
  String slug = 'kafe',
  double rating = 0,
  int ratings = 0,
  int? distance,
  String? address,
}) {
  return Cafe(
    id: id,
    name: name ?? 'Cafe $id',
    category: CafeCategory(id: 1, name: 'Kafe', slug: slug),
    address: address,
    latitude: -6.595,
    longitude: 106.794,
    ratingAvg: rating,
    ratingCount: ratings,
    distanceM: distance,
  );
}

CafePage onePage(List<Cafe> items) {
  return CafePage(items: items, currentPage: 1, lastPage: 1, total: items.length);
}

class FakeCafeRepository extends Fake implements CafeRepository {
  FakeCafeRepository({
    this.pages = const [],
    this.failFirstList = false,
    this.markerList = const [],
    this.markerBuilder,
    this.details = const {},
    this.detailError,
  });

  /// Page n of the results is `pages[n - 1]`. No pages means no results.
  final List<CafePage> pages;
  bool failFirstList;
  final List<CafeMarker> markerList;
  /// Lets a test return different pins for different searches.
  final List<CafeMarker> Function(String? query)? markerBuilder;

  /// Specific details by cafe id; other ids get a generic "Detail id".
  final Map<int, CafeDetail> details;
  final ApiError? detailError;

  /// One entry per call, so tests can check what was asked.
  final List<Map<String, Object?>> listCalls = [];
  final List<Map<String, Object?>> markerCalls = [];
  final List<int> detailCalls = [];

  @override
  Future<List<CafeCategory>> categories() async => defaultCategories;

  @override
  Future<CafePage> list({
    String? query,
    int? categoryId,
    double? minRating,
    double? latitude,
    double? longitude,
    int? maxDistanceM,
    CafeSort? sort,
    int page = 1,
    int perPage = 20,
  }) async {
    listCalls.add({
      'query': query,
      'categoryId': categoryId,
      'minRating': minRating,
      'latitude': latitude,
      'maxDistanceM': maxDistanceM,
      'sort': sort,
      'page': page,
    });

    if (failFirstList) {
      failFirstList = false;
      throw const ApiError(message: 'Server error.', code: 'SERVER_ERROR', statusCode: 500);
    }

    if (pages.isEmpty) {
      return const CafePage(items: [], currentPage: 1, lastPage: 1, total: 0);
    }

    return pages[page - 1];
  }

  @override
  Future<List<CafeMarker>> markers({
    String? bbox,
    int? categoryId,
    String? query,
    double? minRating,
    double? latitude,
    double? longitude,
    int? maxDistanceM,
  }) async {
    markerCalls.add({
      'categoryId': categoryId,
      'query': query,
      'minRating': minRating,
      'latitude': latitude,
      'maxDistanceM': maxDistanceM,
    });

    return markerBuilder?.call(query) ?? markerList;
  }

  @override
  Future<CafeDetail> detail(int id, {double? latitude, double? longitude}) async {
    detailCalls.add(id);

    if (detailError != null) throw detailError!;

    final specific = details[id];
    if (specific != null) {
      // Like the real API, the distance is only known when a position is sent.
      return latitude == null
          ? specific
          : CafeDetail(
              id: specific.id,
              name: specific.name,
              category: specific.category,
              address: specific.address,
              latitude: specific.latitude,
              longitude: specific.longitude,
              ratingAvg: specific.ratingAvg,
              ratingCount: specific.ratingCount,
              distanceM: specific.distanceM ?? 75,
              description: specific.description,
              phone: specific.phone,
              website: specific.website,
              openingHours: specific.openingHours,
              checkIn: specific.checkIn,
              review: specific.review,
            );
    }

    return CafeDetail(
      id: id,
      name: 'Detail $id',
      category: const CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
      latitude: -6.595,
      longitude: 106.794,
      ratingAvg: 0,
      ratingCount: 0,
      address: 'Jl. Contoh',
      distanceM: latitude == null ? null : 75,
    );
  }
}

RouteData sampleRoute(RouteMode mode) {
  return RouteData(
    mode: mode,
    distanceM: 842,
    durationS: mode == RouteMode.walking ? 604 : 180,
    points: const [
      LatLng(-6.5950, 106.7942),
      LatLng(-6.5948, 106.7945),
      LatLng(-6.5953, 106.7948),
    ],
    attribution: 'openrouteservice.org | \u00A9 OpenStreetMap contributors',
  );
}

class FakeRouteRepository extends Fake implements RouteRepository {
  FakeRouteRepository({this.errors = const {}});

  /// An error to throw for a travel mode; other modes succeed.
  final Map<RouteMode, ApiError> errors;

  /// One entry per request, so tests can check what was asked.
  final List<Map<String, Object?>> calls = [];

  @override
  Future<RouteData> route({
    required int cafeId,
    required double latitude,
    required double longitude,
    required RouteMode mode,
  }) async {
    calls.add({'cafeId': cafeId, 'mode': mode, 'latitude': latitude, 'longitude': longitude});

    final error = errors[mode];
    if (error != null) throw error;

    return sampleRoute(mode);
  }
}

CheckInResult sampleCheckInResult({
  int cafeId = 1,
  String cafeName = 'Kopi Detail',
  int total = 10,
  int? rankBefore,
  int? rankAfter,
  List<BadgeSummary> newBadges = const [],
}) {
  return CheckInResult(
    id: 1,
    cafeId: cafeId,
    cafeName: cafeName,
    distanceM: 40,
    pointsAwarded: 10,
    totalPoints: total,
    rankBefore: rankBefore,
    rankAfter: rankAfter,
    newBadges: newBadges,
  );
}

CheckInEntry makeEntry(int id, {String name = 'Kopi Satu', required String date, int points = 10}) {
  return CheckInEntry(
    id: id,
    cafeId: id,
    cafeName: name,
    checkInDate: date,
    pointsAwarded: points,
  );
}

/// Today's date in Jakarta, written like the API writes it (e.g. 2026-11-10).
String isoDay({int daysAgo = 0}) {
  final jakarta = DateTime.now().toUtc().add(const Duration(hours: 7)).subtract(Duration(days: daysAgo));
  final month = jakarta.month.toString().padLeft(2, '0');
  final day = jakarta.day.toString().padLeft(2, '0');

  return '${jakarta.year}-$month-$day';
}

class FakeCheckInRepository extends Fake implements CheckInRepository {
  FakeCheckInRepository({List<Object>? outcomes, this.historyPages = const []})
      : outcomes = outcomes ?? [sampleCheckInResult()];

  /// What each call to [checkIn] does, in order: a [CheckInResult] or an [ApiError].
  /// The last one repeats.
  final List<Object> outcomes;
  final List<CheckInPage> historyPages;

  final List<int> cafeIds = [];
  final List<UserLocation> locations = [];
  int historyCalls = 0;

  @override
  Future<CheckInResult> checkIn(int cafeId, UserLocation location) async {
    cafeIds.add(cafeId);
    locations.add(location);

    final index = cafeIds.length - 1 < outcomes.length ? cafeIds.length - 1 : outcomes.length - 1;
    final outcome = outcomes[index];

    if (outcome is ApiError) throw outcome;

    return outcome as CheckInResult;
  }

  @override
  Future<CheckInPage> history({int page = 1, int perPage = 20}) async {
    historyCalls++;

    if (historyPages.isEmpty) {
      return const CheckInPage(items: [], currentPage: 1, lastPage: 1, total: 0);
    }

    return historyPages[page - 1];
  }
}

LeaderboardEntry rankEntry(int rank, String username, int points, {bool isMe = false}) {
  return LeaderboardEntry(
    rank: rank,
    userId: 100 + rank,
    username: username,
    totalPoints: points,
    totalCheckins: points ~/ 10,
    isMe: isMe,
  );
}

BadgeInfo badgeInfo(
  String code, {
  String? name,
  bool earned = false,
  int? current,
  int target = 5,
  DateTime? earnedAt,
}) {
  return BadgeInfo(
    id: code.length,
    code: code,
    name: name ?? code,
    description: 'Deskripsi $code',
    icon: '\u2615',
    earned: earned,
    earnedAt: earnedAt,
    progress: current == null ? null : BadgeProgress(current: current, target: target),
  );
}

class FakeGamificationRepository extends Fake implements GamificationRepository {
  FakeGamificationRepository({
    this.board = const Leaderboard(entries: [], me: null, total: 0, size: 50),
    this.collection = const BadgeCollection(badges: [], earned: 0, total: 0),
    this.failFirstBoard = false,
  });

  Leaderboard board;
  BadgeCollection collection;
  bool failFirstBoard;
  int leaderboardCalls = 0;
  int badgeCalls = 0;

  @override
  Future<Leaderboard> leaderboard() async {
    leaderboardCalls++;

    if (failFirstBoard) {
      failFirstBoard = false;
      throw const ApiError(message: 'Server error.', code: 'SERVER_ERROR', statusCode: 500);
    }

    return board;
  }

  @override
  Future<BadgeCollection> badges() async {
    badgeCalls++;
    return collection;
  }
}
