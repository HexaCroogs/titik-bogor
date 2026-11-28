import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/map/map_providers.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:latlong2/latlong.dart';

import '../../helpers/blank_tile_provider.dart';
import '../../helpers/fakes.dart';

const _markers = [
  CafeMarker(id: 1, name: 'Kopi Satu', latitude: -6.5950, longitude: 106.7942, categoryId: 1),
  CafeMarker(id: 2, name: 'Kopi Dua', latitude: -6.6000, longitude: 106.8000, categoryId: 1),
];

/// Starts the app on the explore screen and opens the Peta tab.
Future<void> pumpMap(
  WidgetTester tester, {
  required FakeCafeRepository repo,
  FakeLocationService? location,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(repo),
        locationServiceProvider.overrideWithValue(
          location ?? FakeLocationService(currentStatus: LocationStatus.denied),
        ),
        tileProviderProvider.overrideWithValue(BlankTileProvider()),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('segment-1')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the map shows a pin for every cafe and the OpenStreetMap credit', (tester) async {
    await pumpMap(tester, repo: FakeCafeRepository(markerList: _markers));

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byKey(const Key('pin-1')), findsOneWidget);
    expect(find.byKey(const Key('pin-2')), findsOneWidget);
    expect(find.text('\u00A9 OpenStreetMap contributors'), findsOneWidget);
  });

  testWidgets('tapping a pin shows the cafe card, tapping the map clears it', (tester) async {
    await pumpMap(tester, repo: FakeCafeRepository(markerList: _markers));
    expect(find.byKey(const Key('selected-card')), findsNothing);

    await tester.tap(find.byKey(const Key('pin-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('selected-card')), findsOneWidget);
    expect(find.text('Detail 1'), findsOneWidget);

    // A tap on an empty corner of the map deselects the pin.
    await tester.tapAt(tester.getTopLeft(find.byType(FlutterMap)) + const Offset(20, 20));
    // flutter_map waits briefly to see whether the tap is the start of a double tap.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('selected-card')), findsNothing);
  });

  testWidgets('the map asks for the same search and filters as the list', (tester) async {
    final repo = FakeCafeRepository(markerList: _markers);
    await pumpMap(tester, repo: repo);

    await tester.tap(find.byKey(const Key('chip-2')));
    await tester.pumpAndSettle();

    expect(repo.markerCalls.last['categoryId'], 2);

    await tester.enterText(find.byKey(const Key('search')), 'bean');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repo.markerCalls.last['query'], 'bean');
  });

  testWidgets('the map asks for the same minimum rating as the list', (tester) async {
    final repo = FakeCafeRepository(markerList: _markers);
    await pumpMap(tester, repo: repo);
    expect(repo.markerCalls.last['minRating'], isNull);

    await tester.tap(find.byKey(const Key('open-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rating-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('apply-filter')));
    await tester.pumpAndSettle();

    expect(repo.markerCalls.last['minRating'], 4.0);
  });

  testWidgets('the map sends the position once the location is known', (tester) async {
    final repo = FakeCafeRepository(markerList: _markers);
    await pumpMap(tester, repo: repo, location: FakeLocationService());

    expect(repo.markerCalls.last['latitude'], -6.5950);
  });

  testWidgets('shows a message when no cafe matches', (tester) async {
    await pumpMap(tester, repo: FakeCafeRepository());

    expect(find.text(AppStrings.emptyTitle), findsOneWidget);
  });

  testWidgets('the recenter button only appears when the location is known', (tester) async {
    await pumpMap(tester, repo: FakeCafeRepository(markerList: _markers));
    expect(find.byKey(const Key('recenter')), findsNothing);
  });

  testWidgets('the recenter button appears with a known location', (tester) async {
    await pumpMap(
      tester,
      repo: FakeCafeRepository(markerList: _markers),
      location: FakeLocationService(),
    );

    expect(find.byKey(const Key('recenter')), findsOneWidget);
  });

  group('auto-fit', () {
    // Two places far enough apart that the default view cannot show both.
    const north = CafeMarker(id: 10, name: 'Utara', latitude: -6.50, longitude: 106.74, categoryId: 1);
    const south = CafeMarker(id: 11, name: 'Selatan', latitude: -6.68, longitude: 106.88, categoryId: 1);
    const lone = CafeMarker(id: 12, name: 'Tunggal', latitude: -6.56, longitude: 106.85, categoryId: 1);

    MapController controllerOf(WidgetTester tester) {
      return tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    }

    bool shows(MapController controller, CafeMarker pin) {
      return controller.camera.visibleBounds.contains(LatLng(pin.latitude, pin.longitude));
    }

    testWidgets('the camera fits every result when the map opens', (tester) async {
      await pumpMap(tester, repo: FakeCafeRepository(markerList: [north, south]));

      final controller = controllerOf(tester);
      expect(shows(controller, north), isTrue);
      expect(shows(controller, south), isTrue);
    });

    testWidgets('a new search refits the camera to the new results', (tester) async {
      final repo = FakeCafeRepository(
        markerBuilder: (query) => query == 'bean' ? [lone] : [north, south],
      );
      await pumpMap(tester, repo: repo);

      await tester.enterText(find.byKey(const Key('search')), 'bean');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      final controller = controllerOf(tester);
      expect(shows(controller, lone), isTrue);
      // A single result is not zoomed in past the limit.
      expect(controller.camera.zoom, lessThanOrEqualTo(16));
    });

    testWidgets('panning by hand does not refit the camera', (tester) async {
      final repo = FakeCafeRepository(markerList: [north, south]);
      await pumpMap(tester, repo: repo);
      final callsBefore = repo.markerCalls.length;

      final controller = controllerOf(tester);
      controller.move(const LatLng(-6.60, 106.80), 14);
      await tester.pumpAndSettle();

      expect(controller.camera.center.latitude, closeTo(-6.60, 0.0001));
      expect(repo.markerCalls.length, callsBefore);
    });

    testWidgets('the show-all button refits the camera', (tester) async {
      await pumpMap(tester, repo: FakeCafeRepository(markerList: [north, south]));

      final controller = controllerOf(tester);
      controller.move(const LatLng(-7.50, 108.00), 12);
      await tester.pumpAndSettle();
      expect(shows(controller, north), isFalse);

      await tester.tap(find.byKey(const Key('fit-results')));
      await tester.pumpAndSettle();

      expect(shows(controller, north), isTrue);
      expect(shows(controller, south), isTrue);
    });
  });
}
