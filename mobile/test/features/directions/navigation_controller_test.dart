import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/directions/data/route_models.dart';
import 'package:titik_bogor/features/directions/data/route_repository.dart';
import 'package:titik_bogor/features/directions/domain/route_progress.dart';
import 'package:titik_bogor/features/directions/presentation/navigation_controller.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';

import '../../helpers/fakes.dart';

// A straight line going east along latitude -6.6: about 1,106 m in total.
final _route = RouteData(
  mode: RouteMode.walking,
  distanceM: 1106,
  durationS: 800,
  points: const [
    LatLng(-6.6, 106.790),
    LatLng(-6.6, 106.795),
    LatLng(-6.6, 106.800),
  ],
  attribution: 'test',
);

const _destination = LatLng(-6.6, 106.800);

// About 100 m north of the route: clearly off it.
const _offRouteLat = -6.5991;

class NavigationSetup {
  NavigationSetup({FakeRouteRepository? routes})
      : routes = routes ?? FakeRouteRepository(),
        location = FakeLocationService() {
    container = ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        locationServiceProvider.overrideWithValue(location),
        routeRepositoryProvider.overrideWithValue(this.routes),
        navigationClockProvider.overrideWithValue(() => clock),
      ],
    );

    // The provider disposes itself when nobody listens, so keep it alive.
    container.listen(navigationControllerProvider, (_, _) {});
  }

  final FakeRouteRepository routes;
  final FakeLocationService location;
  late final ProviderContainer container;
  DateTime clock = DateTime(2026, 11, 9, 10);

  NavigationState get state => container.read(navigationControllerProvider);

  NavigationController get controller => container.read(navigationControllerProvider.notifier);

  void start({UserLocation? position}) {
    controller.start(route: _route, cafeId: 7, destination: _destination, position: position);
  }

  /// Sends a GPS fix and lets the app react to it.
  Future<void> move(double lat, double lng) async {
    location.emitPosition(fixAt(lat, lng));
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

NavigationSetup makeSetup({FakeRouteRepository? routes}) {
  final setup = NavigationSetup(routes: routes);
  addTearDown(setup.container.dispose);
  return setup;
}

void main() {
  final total = routeLength(_route.points);

  test('starting begins with the whole route ahead', () {
    final setup = makeSetup()..start();

    expect(setup.state.active, isTrue);
    expect(setup.state.points.length, 3);
    expect(setup.state.remainingM, closeTo(total, 1));
    expect(setup.state.remainingS, 800);
  });

  test('a position given at the start is used straight away', () {
    final setup = makeSetup()..start(position: fixAt(-6.6, 106.795));

    expect(setup.state.remainingM, closeTo(total / 2, 2));
  });

  test('moving along the route trims it and counts down', () async {
    final setup = makeSetup()..start();

    await setup.move(-6.6, 106.795);

    expect(setup.state.remainingM, closeTo(total / 2, 2));
    expect(setup.state.remainingS, closeTo(400, 5));
    expect(setup.state.points.first.longitude, closeTo(106.795, 0.00001));
    expect(setup.state.arrived, isFalse);
  });

  test('getting close to the destination counts as arriving', () async {
    final setup = makeSetup()..start();

    await setup.move(-6.6, 106.79985); // about 17 m from the end

    expect(setup.state.arrived, isTrue);
  });

  test('a small detour does not ask for a new route', () async {
    final setup = makeSetup()..start();

    for (var i = 0; i < 4; i++) {
      await setup.move(-6.59978, 106.792); // about 24 m north
    }

    expect(setup.state.offRoute, isFalse);
    expect(setup.routes.calls, isEmpty);
  });

  test('three fixes off the route ask for a new one from the current position', () async {
    final setup = makeSetup()..start();

    for (var i = 0; i < 3; i++) {
      await setup.move(_offRouteLat, 106.792);
    }

    expect(setup.routes.calls.length, 1);
    expect(setup.routes.calls.single['cafeId'], 7);
    expect(setup.routes.calls.single['latitude'], _offRouteLat);
    expect(setup.state.rerouting, isFalse);
  });

  test('a new route is not requested again during the cool-down', () async {
    final setup = makeSetup()..start();

    for (var i = 0; i < 6; i++) {
      await setup.move(_offRouteLat, 106.792);
    }
    expect(setup.routes.calls.length, 1);

    // Twenty-one seconds later, still off the route: now it may ask again.
    setup.clock = setup.clock.add(const Duration(seconds: 21));
    await setup.move(_offRouteLat, 106.792);

    expect(setup.routes.calls.length, 2);
  });

  test('a failed re-route keeps following the old route', () async {
    final setup = makeSetup(
      routes: FakeRouteRepository(
        errors: {
          RouteMode.walking: const ApiError(
            message: 'Routing is not available right now.',
            code: 'ROUTING_UNAVAILABLE',
            statusCode: 503,
          ),
        },
      ),
    )..start();

    for (var i = 0; i < 3; i++) {
      await setup.move(_offRouteLat, 106.792);
    }

    expect(setup.routes.calls.length, 1);
    expect(setup.state.active, isTrue);
    expect(setup.state.rerouting, isFalse);
    expect(setup.state.points.last, _destination);
  });

  test('stopping ignores later positions', () async {
    final setup = makeSetup()..start();

    setup.controller.stop();
    await setup.move(-6.6, 106.795);

    expect(setup.state.active, isFalse);
    expect(setup.state.position, isNull);
  });
}
