import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_error.dart';
import '../../location/data/location_service.dart';
import '../data/route_models.dart';
import '../data/route_repository.dart';
import '../domain/route_progress.dart';

class NavigationState {
  const NavigationState({
    this.active = false,
    this.position,
    this.points = const [],
    this.remainingM = 0,
    this.remainingS = 0,
    this.arrived = false,
    this.rerouting = false,
    this.offRoute = false,
  });

  final bool active;

  /// The latest position fix.
  final UserLocation? position;

  /// The part of the route still ahead.
  final List<LatLng> points;

  final double remainingM;
  final int remainingS;
  final bool arrived;
  final bool rerouting;
  final bool offRoute;

  NavigationState copyWith({bool? rerouting}) {
    return NavigationState(
      active: active,
      position: position,
      points: points,
      remainingM: remainingM,
      remainingS: remainingS,
      arrived: arrived,
      rerouting: rerouting ?? this.rerouting,
      offRoute: offRoute,
    );
  }
}

/// What time it is. Tests replace this to control the re-route cool-down.
typedef NavigationClock = DateTime Function();

final navigationClockProvider = Provider<NavigationClock>((ref) => DateTime.now);

/// Follows the user along a route: trims what was passed, counts down, detects
/// arrival and asks for a new route when the user leaves the old one.
class NavigationController extends Notifier<NavigationState> {
  static const _arrivalRadiusM = 30.0;
  static const _offRouteMinM = 40.0;
  static const _offRouteFixes = 3;
  static const _rerouteCooldown = Duration(seconds: 20);

  StreamSubscription<UserLocation>? _subscription;
  bool _disposed = false;

  List<LatLng> _points = const [];
  int _totalSeconds = 0;
  double _totalMeters = 0;
  int _cafeId = 0;
  LatLng _destination = const LatLng(0, 0);
  RouteMode _mode = RouteMode.walking;
  int _segment = 0;
  int _offRouteStreak = 0;
  DateTime? _lastReroute;
  bool _rerouting = false;

  @override
  NavigationState build() {
    ref.onDispose(() {
      _disposed = true;
      _subscription?.cancel();
    });

    return const NavigationState();
  }

  /// Starts following [route]. Pass [position] if it is already known.
  void start({
    required RouteData route,
    required int cafeId,
    required LatLng destination,
    UserLocation? position,
  }) {
    _subscription?.cancel();

    _points = route.points;
    _totalSeconds = route.durationS;
    _totalMeters = routeLength(route.points);
    _cafeId = cafeId;
    _destination = destination;
    _mode = route.mode;
    _segment = 0;
    _offRouteStreak = 0;
    _lastReroute = null;
    _rerouting = false;

    state = NavigationState(
      active: true,
      points: route.points,
      remainingM: _totalMeters,
      remainingS: route.durationS,
    );

    _subscription = ref.read(locationServiceProvider).positionStream().listen(
          _onPosition,
          onError: (Object _) {},
        );

    if (position != null) _onPosition(position);
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
    state = const NavigationState();
  }

  void _onPosition(UserLocation fix) {
    if (_disposed || !state.active || _points.length < 2) return;

    final user = LatLng(fix.latitude, fix.longitude);
    final progress = measureProgress(_points, user, fromSegment: math.max(0, _segment - 1));
    _segment = progress.segment;

    final arrived = metersBetween(user, _destination) <= _arrivalRadiusM ||
        progress.remainingM <= _arrivalRadiusM;

    // A poor GPS fix gets more room before we call the user "off route".
    final threshold = math.max(_offRouteMinM, fix.accuracyMeters * 1.5);
    final offRoute = progress.offRouteM > threshold;
    _offRouteStreak = offRoute ? _offRouteStreak + 1 : 0;

    state = NavigationState(
      active: true,
      position: fix,
      points: progress.remainingPoints,
      remainingM: progress.remainingM,
      remainingS: estimateRemainingSeconds(
        totalSeconds: _totalSeconds,
        totalMeters: _totalMeters,
        remainingMeters: progress.remainingM,
      ),
      arrived: arrived,
      rerouting: _rerouting,
      offRoute: offRoute,
    );

    if (!arrived && _offRouteStreak >= _offRouteFixes) _reroute(fix);
  }

  Future<void> _reroute(UserLocation fix) async {
    final now = ref.read(navigationClockProvider)();
    final last = _lastReroute;

    if (_rerouting || (last != null && now.difference(last) < _rerouteCooldown)) return;

    _rerouting = true;
    _lastReroute = now;
    state = state.copyWith(rerouting: true);

    try {
      final route = await ref.read(routeRepositoryProvider).route(
            cafeId: _cafeId,
            latitude: fix.latitude,
            longitude: fix.longitude,
            mode: _mode,
          );

      if (_disposed || !state.active) return;

      _points = route.points;
      _totalSeconds = route.durationS;
      _totalMeters = routeLength(route.points);
      _segment = 0;
      _offRouteStreak = 0;
      _rerouting = false;
      _onPosition(fix);
    } on ApiError {
      // Keep following the old route and try again after the cool-down.
    } finally {
      _rerouting = false;
      if (!_disposed && state.active) state = state.copyWith(rerouting: false);
    }
  }
}

final navigationControllerProvider =
    NotifierProvider.autoDispose<NavigationController, NavigationState>(
  NavigationController.new,
);
