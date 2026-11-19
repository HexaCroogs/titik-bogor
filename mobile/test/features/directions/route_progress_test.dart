import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:titik_bogor/features/directions/domain/route_progress.dart';

// A straight line going east along latitude -6.6: about 1,106 m in total.
const _route = [
  LatLng(-6.6, 106.790),
  LatLng(-6.6, 106.795),
  LatLng(-6.6, 106.800),
];

void main() {
  final total = routeLength(_route);

  test('distances agree with the real world', () {
    expect(total, closeTo(1106, 5));
    expect(metersBetween(_route.first, _route.last), closeTo(total, 0.5));
  });

  test('at the start nothing has been covered', () {
    final progress = measureProgress(_route, _route.first);

    expect(progress.segment, 0);
    expect(progress.offRouteM, closeTo(0, 0.5));
    expect(progress.remainingM, closeTo(total, 1));
    expect(progress.remainingPoints.first.longitude, closeTo(106.790, 0.00001));
  });

  test('halfway, about half is left and the covered part is trimmed', () {
    final progress = measureProgress(_route, const LatLng(-6.6, 106.795));

    expect(progress.remainingM, closeTo(total / 2, 2));
    expect(progress.remainingPoints.first.longitude, closeTo(106.795, 0.00001));
    expect(progress.remainingPoints.last, _route.last);
  });

  test('a point beside the route is measured as off route', () {
    // About 33 m north of the middle.
    final progress = measureProgress(_route, const LatLng(-6.5997, 106.795));

    expect(progress.offRouteM, closeTo(33, 2));
    expect(progress.remainingM, closeTo(total / 2, 3));
  });

  test('past the end nothing is left', () {
    final progress = measureProgress(_route, const LatLng(-6.6, 106.8010));

    expect(progress.remainingM, closeTo(0, 0.5));
    expect(progress.remainingPoints.last, _route.last);
  });

  test('progress never moves backwards when a starting piece is given', () {
    // Close to the first piece, but the user is already known to be on the second.
    final progress = measureProgress(_route, const LatLng(-6.6, 106.7920), fromSegment: 1);

    expect(progress.segment, 1);
    expect(progress.offRouteM, greaterThan(300));
  });

  test('the remaining time follows the remaining distance', () {
    expect(
      estimateRemainingSeconds(totalSeconds: 600, totalMeters: 1000, remainingMeters: 250),
      150,
    );
    expect(
      estimateRemainingSeconds(totalSeconds: 600, totalMeters: 1000, remainingMeters: 2000),
      600,
    );
    expect(
      estimateRemainingSeconds(totalSeconds: 600, totalMeters: 0, remainingMeters: 10),
      0,
    );
  });
}
