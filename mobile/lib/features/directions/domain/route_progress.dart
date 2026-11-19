import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

const _distance = Distance();

/// Meters between two points along the earth's surface.
double metersBetween(LatLng a, LatLng b) => _distance.as(LengthUnit.Meter, a, b);

/// The length of a route line in meters.
double routeLength(List<LatLng> points) {
  var total = 0.0;

  for (var i = 0; i < points.length - 1; i++) {
    total += metersBetween(points[i], points[i + 1]);
  }

  return total;
}

/// How long is left, assuming the same pace as the whole route.
int estimateRemainingSeconds({
  required int totalSeconds,
  required double totalMeters,
  required double remainingMeters,
}) {
  if (totalMeters <= 0) return 0;

  final share = (remainingMeters / totalMeters).clamp(0.0, 1.0).toDouble();

  return (totalSeconds * share).round();
}

/// Where a user is along a route line.
class RouteProgress {
  const RouteProgress({
    required this.snapped,
    required this.segment,
    required this.offRouteM,
    required this.remainingM,
    required this.remainingPoints,
  });

  /// The closest point on the route to the user.
  final LatLng snapped;

  /// Which piece of the line the user is on (0 is the first piece).
  final int segment;

  /// How far the user is from the line, in meters.
  final double offRouteM;

  /// How much of the line is left, in meters.
  final double remainingM;

  /// The part of the line still ahead: the snapped point, then the rest.
  final List<LatLng> remainingPoints;
}

/// Finds the closest point on [route] to [user].
///
/// [fromSegment] is the earliest piece of the line to consider. Pass the piece
/// the user was on a moment ago (minus one) so progress never jumps backwards.
RouteProgress measureProgress(List<LatLng> route, LatLng user, {int fromSegment = 0}) {
  assert(route.length >= 2, 'A route needs at least two points');

  var bestSegment = 0;
  var bestT = 0.0;
  var bestDistance = double.infinity;

  for (var i = fromSegment.clamp(0, route.length - 2); i < route.length - 1; i++) {
    final t = _projection(route[i], route[i + 1], user);
    final distance = metersBetween(user, _lerp(route[i], route[i + 1], t));

    // A later piece has to be clearly closer to win, so ties keep the earlier one.
    if (distance < bestDistance - 1) {
      bestDistance = distance;
      bestSegment = i;
      bestT = t;
    }
  }

  final snapped = _lerp(route[bestSegment], route[bestSegment + 1], bestT);
  final remainingPoints = [snapped, ...route.sublist(bestSegment + 1)];

  return RouteProgress(
    snapped: snapped,
    segment: bestSegment,
    offRouteM: bestDistance,
    remainingM: routeLength(remainingPoints),
    remainingPoints: remainingPoints,
  );
}

/// Where along the piece a-b the point p is closest: 0 is at a, 1 is at b.
double _projection(LatLng a, LatLng b, LatLng p) {
  // A flat approximation is accurate enough over a few hundred meters.
  final cosLat = math.cos(a.latitudeInRad);

  double x(LatLng q) => (q.longitude - a.longitude) * cosLat * 111320;
  double y(LatLng q) => (q.latitude - a.latitude) * 110574;

  final bx = x(b);
  final by = y(b);
  final lengthSquared = bx * bx + by * by;

  if (lengthSquared == 0) return 0;

  return ((x(p) * bx + y(p) * by) / lengthSquared).clamp(0.0, 1.0).toDouble();
}

LatLng _lerp(LatLng a, LatLng b, double t) {
  return LatLng(
    a.latitude + (b.latitude - a.latitude) * t,
    a.longitude + (b.longitude - a.longitude) * t,
  );
}
