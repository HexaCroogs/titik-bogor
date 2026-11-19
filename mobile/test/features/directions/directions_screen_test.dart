import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/map/map_providers.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/core/utils/url_opener.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/directions/data/route_models.dart';
import 'package:titik_bogor/features/directions/data/route_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/core/utils/format.dart';
import 'package:titik_bogor/features/directions/domain/route_progress.dart';

import '../../helpers/blank_tile_provider.dart';
import '../../helpers/fakes.dart';

/// Remembers every link the app tried to open.
class UrlRecorder {
  final List<Uri> opened = [];

  Future<bool> call(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

const _cafe = CafeDetail(
  id: 1,
  name: 'Kopi Detail',
  category: CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
  address: 'Jalan Raya Pajajaran',
  latitude: -6.5953,
  longitude: 106.7948,
  ratingAvg: 0,
  ratingCount: 0,
);

/// Starts the app and opens the route screen: list, then detail, then "Petunjuk arah".
Future<void> openRoute(
  WidgetTester tester, {
  required FakeRouteRepository routes,
  FakeLocationService? location,
  UrlRecorder? urls,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final repo = FakeCafeRepository(
    pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
    details: {1: _cafe},
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(repo),
        routeRepositoryProvider.overrideWithValue(routes),
        locationServiceProvider.overrideWithValue(
          location ?? FakeLocationService(),
        ),
        urlOpenerProvider.overrideWithValue((urls ?? UrlRecorder()).call),
        tileProviderProvider.overrideWithValue(BlankTileProvider()),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Kopi Satu'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('directions')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Petunjuk arah opens the route screen with time, distance and credit',
      (tester) async {
    final routes = FakeRouteRepository();

    await openRoute(tester, routes: routes);

    expect(find.text(AppStrings.routeTitle), findsOneWidget);
    expect(find.text('10 mnt'), findsOneWidget);
    expect(find.text('842 m'), findsOneWidget);
    expect(find.textContaining('openrouteservice.org'), findsOneWidget);
    expect(routes.calls.single['mode'], RouteMode.walking);
    expect(routes.calls.single['cafeId'], 1);
  });

  testWidgets('the camera is fitted to the whole route', (tester) async {
    await openRoute(tester, routes: FakeRouteRepository());

    final controller = tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    final bounds = controller.camera.visibleBounds;

    // The user (start) and the cafe (destination) are both in view.
    expect(bounds.contains(const LatLng(-6.5950, 106.7942)), isTrue);
    expect(bounds.contains(const LatLng(-6.5953, 106.7948)), isTrue);
  });

  testWidgets('switching to driving asks for the driving route', (tester) async {
    final routes = FakeRouteRepository();
    await openRoute(tester, routes: routes);

    await tester.tap(find.byKey(const Key('segment-1')));
    await tester.pumpAndSettle();

    expect(routes.calls.last['mode'], RouteMode.driving);
    expect(find.text('3 mnt'), findsOneWidget);
  });

  testWidgets('a place too far to walk offers the driving route', (tester) async {
    final routes = FakeRouteRepository(
      errors: {
        RouteMode.walking: const ApiError(
          message: 'This place is too far to walk. Try the driving route.',
          code: 'ROUTE_TOO_FAR',
          statusCode: 422,
        ),
      },
    );

    await openRoute(tester, routes: routes);
    expect(find.text(AppStrings.routeTooFar), findsOneWidget);

    await tester.tap(find.byKey(const Key('switch-driving')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.routeTooFar), findsNothing);
    expect(find.text('3 mnt'), findsOneWidget);
  });

  testWidgets('when routing is unavailable, Google Maps still works', (tester) async {
    final urls = UrlRecorder();
    final routes = FakeRouteRepository(
      errors: {
        RouteMode.walking: const ApiError(
          message: 'Routing is not available right now.',
          code: 'ROUTING_UNAVAILABLE',
          statusCode: 503,
        ),
      },
    );

    await openRoute(tester, routes: routes, urls: urls);
    expect(find.text(AppStrings.routeUnavailable), findsOneWidget);
    expect(find.byKey(const Key('route-retry')), findsOneWidget);

    await tester.tap(find.byKey(const Key('google-maps')));
    await tester.pumpAndSettle();

    final opened = urls.opened.single;
    expect(opened.host, 'www.google.com');
    expect(opened.queryParameters['destination'], '-6.5953,106.7948');
    expect(opened.queryParameters['travelmode'], 'walking');
  });

  testWidgets('Google Maps gets the travel mode that is selected', (tester) async {
    final urls = UrlRecorder();
    await openRoute(tester, routes: FakeRouteRepository(), urls: urls);

    await tester.tap(find.byKey(const Key('segment-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('google-maps')));
    await tester.pumpAndSettle();

    expect(urls.opened.single.queryParameters['travelmode'], 'driving');
  });

  testWidgets('without a location it asks for one, then shows the route', (tester) async {
    final routes = FakeRouteRepository();
    final location = FakeLocationService(
      currentStatus: LocationStatus.denied,
      requestResult: LocationStatus.granted,
    );

    await openRoute(tester, routes: routes, location: location);

    expect(find.text(AppStrings.routeNeedsLocation), findsOneWidget);
    expect(routes.calls, isEmpty);

    await tester.tap(find.byKey(const Key('allow-location')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.routeNeedsLocation), findsNothing);
    expect(routes.calls.single['mode'], RouteMode.walking);
    expect(find.text('10 mnt'), findsOneWidget);
  });

  group('live following', () {
    MapController mapOf(WidgetTester tester) {
      return tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    }

    testWidgets('Mulai follows the user: zoomed in, counting down', (tester) async {
      final location = FakeLocationService();
      await openRoute(tester, routes: FakeRouteRepository(), location: location);

      await tester.tap(find.byKey(const Key('start-live')));
      await tester.pumpAndSettle();

      expect(mapOf(tester).camera.zoom, greaterThanOrEqualTo(17));
      expect(find.byKey(const Key('stop-live')), findsOneWidget);
      expect(find.byKey(const Key('start-live')), findsNothing);

      final points = sampleRoute(RouteMode.walking).points;
      expect(find.text(formatDistance(routeLength(points).round())), findsOneWidget);

      // The user walks to the second point of the route.
      location.emitPosition(fixAt(-6.5948, 106.7945));
      await tester.pumpAndSettle();

      expect(find.text(formatDistance(routeLength(points.sublist(1)).round())), findsOneWidget);
    });

    testWidgets('arriving shows the arrival message', (tester) async {
      final location = FakeLocationService();
      await openRoute(tester, routes: FakeRouteRepository(), location: location);

      await tester.tap(find.byKey(const Key('start-live')));
      await tester.pumpAndSettle();

      // The cafe is the last point of the route.
      location.emitPosition(fixAt(-6.5953, 106.7948));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.arrived), findsOneWidget);
    });

    testWidgets('Selesai returns to the overview of the whole route', (tester) async {
      await openRoute(tester, routes: FakeRouteRepository(), location: FakeLocationService());

      await tester.tap(find.byKey(const Key('start-live')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stop-live')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('start-live')), findsOneWidget);
      expect(find.byKey(const Key('stop-live')), findsNothing);
      expect(find.text('10 mnt'), findsOneWidget);
    });

    testWidgets('the travel mode cannot be changed while following', (tester) async {
      final routes = FakeRouteRepository();
      await openRoute(tester, routes: routes, location: FakeLocationService());

      await tester.tap(find.byKey(const Key('start-live')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('segment-1')), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(routes.calls.length, 1);
    });

    testWidgets('dragging the map stops following until the user asks again', (tester) async {
      final location = FakeLocationService();
      await openRoute(tester, routes: FakeRouteRepository(), location: location);

      await tester.tap(find.byKey(const Key('start-live')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recenter')), findsNothing);

      await tester.drag(find.byType(FlutterMap), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recenter')), findsOneWidget);

      // New positions no longer move the camera.
      final before = mapOf(tester).camera.center;
      location.emitPosition(fixAt(-6.5948, 106.7945));
      await tester.pumpAndSettle();
      expect(mapOf(tester).camera.center.latitude, closeTo(before.latitude, 1e-9));
      expect(mapOf(tester).camera.center.longitude, closeTo(before.longitude, 1e-9));

      // The round button brings the camera back to the user.
      await tester.tap(find.byKey(const Key('recenter')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('recenter')), findsNothing);
      expect(mapOf(tester).camera.center.latitude, closeTo(-6.5948, 0.0005));
    });
  });
}
