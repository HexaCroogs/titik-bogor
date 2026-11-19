import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus { granted, denied, deniedForever, serviceDisabled }

/// One position fix, with what check-in will need later to validate it.
class UserLocation {
  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
    this.isMocked = false,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime capturedAt;
  final bool isMocked;
}

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => 'LocationException: $message';
}

/// The app talks to this interface, so tests can replace the real GPS.
abstract class LocationService {
  /// The current permission state. Never shows a prompt.
  Future<LocationStatus> status();

  /// Shows the system permission prompt if it can still be shown.
  Future<LocationStatus> requestPermission();

  /// One position reading. Throws [LocationException] if it fails.
  ///
  /// With [allowCached], a recent position the phone already knows is accepted
  /// when a fresh reading is slow. Use that for browsing, never for check-in.
  Future<UserLocation> currentLocation({bool allowCached = false});

  /// Emits true or false whenever the phone's location switch is turned on or off.
  Stream<bool> serviceEnabledChanges();

  /// Position updates while the app is open, one for every [distanceFilterM]
  /// meters of movement.
  Stream<UserLocation> positionStream({int distanceFilterM = 5});

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  /// How old a remembered position may be to still be useful for browsing.
  static const _maxCachedAge = Duration(minutes: 30);

  @override
  Future<LocationStatus> status() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationStatus.serviceDisabled;
    }

    return _map(await Geolocator.checkPermission());
  }

  @override
  Future<LocationStatus> requestPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationStatus.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    return _map(permission);
  }

  @override
  Future<UserLocation> currentLocation({bool allowCached = false}) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return _from(position);
    } on Exception catch (e) {
      if (allowCached) {
        final remembered = await _lastKnown();
        if (remembered != null) return remembered;
      }

      throw LocationException('Could not read the current location: $e');
    }
  }

  @override
  Stream<bool> serviceEnabledChanges() {
    return Geolocator.getServiceStatusStream().map((status) => status == ServiceStatus.enabled);
  }

  @override
  Stream<UserLocation> positionStream({int distanceFilterM = 5}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterM,
      ),
    ).map(_from);
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<UserLocation?> _lastKnown() async {
    try {
      final position = await Geolocator.getLastKnownPosition();

      if (position == null) return null;

      final location = _from(position);

      return DateTime.now().difference(location.capturedAt) <= _maxCachedAge ? location : null;
    } on Exception {
      return null;
    }
  }

  UserLocation _from(Position position) {
    return UserLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      capturedAt: position.timestamp,
      isMocked: position.isMocked,
    );
  }

  LocationStatus _map(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return LocationStatus.granted;
      case LocationPermission.deniedForever:
        return LocationStatus.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationStatus.denied;
    }
  }
}

final locationServiceProvider = Provider<LocationService>((ref) {
  return const GeolocatorLocationService();
});
