import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/location_service.dart';

sealed class LocationState {
  const LocationState();
}

/// Nothing asked yet.
class LocationIdle extends LocationState {
  const LocationIdle();
}

class LocationLoading extends LocationState {
  const LocationLoading();
}

class LocationReady extends LocationState {
  const LocationReady(this.location);

  final UserLocation location;
}

/// Permission denied, permanently denied, or location switched off.
class LocationUnavailable extends LocationState {
  const LocationUnavailable(this.reason);

  final LocationStatus reason;
}

/// Permission is fine but the reading failed (for example a timeout indoors).
class LocationFailed extends LocationState {
  const LocationFailed(this.message);

  final String message;
}

class LocationController extends Notifier<LocationState> {
  StreamSubscription<bool>? _serviceWatcher;

  @override
  LocationState build() {
    ref.onDispose(() => _serviceWatcher?.cancel());

    return const LocationIdle();
  }

  /// Reads the position only if permission was already granted. Never prompts,
  /// so it is safe to call when a screen opens or the app comes back.
  Future<void> restore() async {
    _watchService();

    if (state is LocationLoading) return;

    try {
      final status = await ref.read(locationServiceProvider).status();

      if (status == LocationStatus.granted) {
        await _read();
      } else if (status == LocationStatus.denied) {
        state = const LocationIdle();
      } else {
        state = LocationUnavailable(status);
      }
    } on Exception {
      // Location is optional: if it cannot even be checked, browse without distances.
      state = const LocationIdle();
    }
  }

  /// Asks for permission if needed, then reads the position.
  Future<void> request() async {
    _watchService();
    state = const LocationLoading();

    try {
      final status = await ref.read(locationServiceProvider).requestPermission();

      if (status == LocationStatus.granted) {
        await _read();
      } else {
        state = LocationUnavailable(status);
      }
    } on Exception catch (e) {
      state = LocationFailed(e.toString());
    }
  }

  /// Reads a fresh position (permission must already be granted).
  Future<void> refresh() => _read();

  /// Reacts when the user switches the phone's location on or off,
  /// even while the app stays open.
  void _watchService() {
    if (_serviceWatcher != null) return;

    _serviceWatcher = ref.read(locationServiceProvider).serviceEnabledChanges().listen(
      (enabled) {
        if (enabled) {
          restore();
        } else {
          state = const LocationUnavailable(LocationStatus.serviceDisabled);
        }
      },
      onError: (Object _) {},
    );
  }

  Future<void> _read() async {
    state = const LocationLoading();

    try {
      // Browsing: a recent remembered position is fine if a fresh fix is slow.
      state = LocationReady(
        await ref.read(locationServiceProvider).currentLocation(allowCached: true),
      );
    } on LocationException catch (e) {
      state = LocationFailed(e.message);
    }
  }
}

final locationControllerProvider = NotifierProvider<LocationController, LocationState>(
  LocationController.new,
);
