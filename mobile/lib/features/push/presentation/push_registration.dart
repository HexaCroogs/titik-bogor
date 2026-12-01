import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/push/push_service.dart';
import '../data/device_repository.dart';

/// Keeps the server's list of this user's phones right.
class PushRegistration {
  PushRegistration(this._ref);

  final Ref _ref;

  Future<void> register(String token) {
    return _ref.read(deviceRepositoryProvider).register(token);
  }

  /// Takes this phone off the signed-in user, for signing out. It never throws and
  /// never waits long, because signing out must not depend on Firebase or the network.
  Future<void> unregister() async {
    final push = _ref.read(pushServiceProvider);

    try {
      final token = await push.token().timeout(const Duration(seconds: 3));

      if (token != null) {
        await _ref.read(deviceRepositoryProvider).unregister(token);
      }
    } on ApiError {
      // The server keeps the phone for now. Deleting the token below makes it useless.
    } on Exception {
      // No token in time (offline, or Firebase is off). Nothing to remove.
    }

    await forget();
  }

  /// Makes this phone's address useless, so nothing more is sent to it.
  Future<void> forget() async {
    try {
      await _ref.read(pushServiceProvider).deleteToken().timeout(const Duration(seconds: 3));
    } on Exception {
      // Firebase is off or unreachable: there is nothing else to do.
    }
  }
}

final pushRegistrationProvider = Provider<PushRegistration>(PushRegistration.new);
