import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../cafes/presentation/cafe_map_providers.dart';
import '../../location/data/location_service.dart';
import '../data/check_in_models.dart';
import '../data/check_in_repository.dart';
import 'check_in_history.dart';
import '../../gamification/data/gamification_repository.dart';
import '../../notifications/presentation/notification_list_controller.dart';

/// Why a check-in did not count.
enum CheckInProblem {
  tooFar,
  alreadyToday,
  staleLocation,
  lowAccuracy,
  mockLocation,
  noPermission,
  permissionBlocked,
  locationOff,
  locationTimeout,
  notFound,
  rateLimited,
  emailNotVerified,
  offline,
  other,
}

class CheckInFailure {
  const CheckInFailure(this.problem, {this.distanceM, this.radiusM});

  /// The server refused (or the network failed).
  factory CheckInFailure.fromApi(ApiError error) {
    switch (error.code) {
      case 'CHECKIN_OUT_OF_RANGE':
        return CheckInFailure(
          CheckInProblem.tooFar,
          distanceM: (error.details['distance_m'] as num?)?.toInt(),
          radiusM: (error.details['radius_m'] as num?)?.toInt(),
        );
      case 'ALREADY_CHECKED_IN':
        return const CheckInFailure(CheckInProblem.alreadyToday);
      case 'CHECKIN_STALE_LOCATION':
        return const CheckInFailure(CheckInProblem.staleLocation);
      case 'CHECKIN_ACCURACY_TOO_LOW':
        return const CheckInFailure(CheckInProblem.lowAccuracy);
      case 'CHECKIN_MOCK_LOCATION':
        return const CheckInFailure(CheckInProblem.mockLocation);
      case 'NOT_FOUND':
        return const CheckInFailure(CheckInProblem.notFound);
      case 'TOO_MANY_REQUESTS':
        return const CheckInFailure(CheckInProblem.rateLimited);
      case 'EMAIL_NOT_VERIFIED':
        return const CheckInFailure(CheckInProblem.emailNotVerified);
      case 'NETWORK_ERROR':
        return const CheckInFailure(CheckInProblem.offline);
      default:
        return const CheckInFailure(CheckInProblem.other);
    }
  }

  /// The phone would not give us a position.
  factory CheckInFailure.fromStatus(LocationStatus status) {
    switch (status) {
      case LocationStatus.denied:
        return const CheckInFailure(CheckInProblem.noPermission);
      case LocationStatus.deniedForever:
        return const CheckInFailure(CheckInProblem.permissionBlocked);
      case LocationStatus.serviceDisabled:
        return const CheckInFailure(CheckInProblem.locationOff);
      case LocationStatus.granted:
        return const CheckInFailure(CheckInProblem.other);
    }
  }

  final CheckInProblem problem;
  final int? distanceM;
  final int? radiusM;
}

sealed class CheckInState {
  const CheckInState();
}

/// Reading the position and waiting for the server.
class CheckInLocating extends CheckInState {
  const CheckInLocating();
}

class CheckInSuccess extends CheckInState {
  const CheckInSuccess(this.result);

  final CheckInResult result;
}

class CheckInFailed extends CheckInState {
  const CheckInFailed(this.failure);

  final CheckInFailure failure;
}

/// Runs one check-in: asks for permission, takes a fresh GPS reading, and sends
/// it to the server, which decides.
class CheckInController extends Notifier<CheckInState> {
  bool _disposed = false;

  @override
  CheckInState build() {
    ref.onDispose(() => _disposed = true);

    return const CheckInLocating();
  }

  Future<void> run(int cafeId) async {
    state = const CheckInLocating();

    final outcome = await _attempt(cafeId);

    // The user left the screen while we were waiting.
    if (_disposed) return;

    state = outcome;

    if (outcome is CheckInSuccess) {
      // The cafe's "checked in today", the history and the user's totals changed.
      ref.invalidate(cafeDetailProvider(cafeId));
      ref.invalidate(checkInHistoryProvider);
      ref.invalidate(leaderboardProvider);
      ref.invalidate(badgesProvider);

      // The check-in, the rank and any badge are in the inbox now.
      ref.invalidate(unreadNotificationsProvider);
      ref.invalidate(notificationListControllerProvider);

      try {
        await ref.read(authControllerProvider.notifier).refreshUser();
      } on Exception {
        // The totals refresh the next time the app starts.
      }
    }
  }

  /// Admins and verified users may check in. The phone's copy of the user could be out of date
  /// (verified on another device), so an unverified user is loaded again before being refused.
  Future<bool> _emailIsVerified() async {
    final user = ref.read(authControllerProvider).value;

    if (user == null || user.emailVerified || user.isAdmin) return true;

    await ref.read(authControllerProvider.notifier).refreshUser();

    final fresh = ref.read(authControllerProvider).value;

    return fresh == null || fresh.emailVerified || fresh.isAdmin;
  }

  Future<CheckInState> _attempt(int cafeId) async {
    final service = ref.read(locationServiceProvider);
    final repository = ref.read(checkInRepositoryProvider);

    try {
      // The server refuses check-ins until the email is verified. Say so before asking for location.
      if (!await _emailIsVerified()) {
        return const CheckInFailed(CheckInFailure(CheckInProblem.emailNotVerified));
      }

      final status = await service.requestPermission();

      if (status != LocationStatus.granted) {
        return CheckInFailed(CheckInFailure.fromStatus(status));
      }

      // A fresh reading, never a remembered one: this is what counts for points.
      final fix = await service.currentLocation();

      return CheckInSuccess(await repository.checkIn(cafeId, fix));
    } on LocationException {
      return const CheckInFailed(CheckInFailure(CheckInProblem.locationTimeout));
    } on ApiError catch (e) {
      return CheckInFailed(CheckInFailure.fromApi(e));
    }
  }
}

final checkInControllerProvider = NotifierProvider.autoDispose<CheckInController, CheckInState>(
  CheckInController.new,
);
