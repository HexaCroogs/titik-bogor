import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';

import '../../helpers/fakes.dart';

/// Starts the app signed in, on the explore screen.
Future<void> pumpExplore(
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
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the title, the count, the categories and the cafes', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu'), makeCafe(2, name: 'Kopi Dua')])],
    );

    await pumpExplore(tester, repo: repo);

    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
    expect(find.text(AppStrings.exploreCount(2)), findsOneWidget);
    expect(find.text('Kopi Satu'), findsOneWidget);
    expect(find.text('Kopi Dua'), findsOneWidget);
    expect(find.byKey(const Key('chip-all')), findsOneWidget);
    expect(find.text('Warmindo'), findsOneWidget);
  });

  testWidgets('cards show the rating or a no-reviews hint, and the distance', (tester) async {
    final repo = FakeCafeRepository(
      pages: [
        onePage([
          makeCafe(1, name: 'Rated', rating: 4.7, ratings: 331, distance: 450),
          makeCafe(2, name: 'Unrated'),
        ]),
      ],
    );

    await pumpExplore(tester, repo: repo);

    expect(find.text('\u2605 4,7 (331) \u00B7 450 m'), findsOneWidget);
    expect(find.text(AppStrings.noReviews), findsOneWidget);
  });

  testWidgets('the search waits for a pause in typing', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
    await pumpExplore(tester, repo: repo);
    expect(repo.listCalls.length, 1);

    await tester.enterText(find.byKey(const Key('search')), 'bean');
    await tester.pump(const Duration(milliseconds: 100));
    expect(repo.listCalls.length, 1);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repo.listCalls.length, 2);
    expect(repo.listCalls.last['query'], 'bean');
  });

  testWidgets('a category chip filters the list', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
    await pumpExplore(tester, repo: repo);

    await tester.tap(find.byKey(const Key('chip-2')));
    await tester.pumpAndSettle();

    expect(repo.listCalls.last['categoryId'], 2);
  });

  testWidgets('shows a friendly message when nothing matches', (tester) async {
    await pumpExplore(tester, repo: FakeCafeRepository());

    expect(find.text(AppStrings.emptyTitle), findsOneWidget);
    expect(find.text(AppStrings.emptyBody), findsOneWidget);
  });

  testWidgets('a failed load can be retried', (tester) async {
    final repo = FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      failFirstList: true,
    );

    await pumpExplore(tester, repo: repo);
    expect(find.text(AppStrings.loadError), findsOneWidget);

    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Satu'), findsOneWidget);
    expect(find.text(AppStrings.loadError), findsNothing);
  });

  testWidgets('allowing the location sorts by distance', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1, distance: 450)])]);
    final location = FakeLocationService(
      currentStatus: LocationStatus.denied,
      requestResult: LocationStatus.granted,
    );

    await pumpExplore(tester, repo: repo, location: location);
    expect(find.text(AppStrings.locationPrompt), findsOneWidget);
    expect(repo.listCalls.last['sort'], CafeSort.name);

    await tester.tap(find.byKey(const Key('allow-location')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('allow-location')), findsNothing);
    expect(repo.listCalls.last['latitude'], -6.5950);
    expect(repo.listCalls.last['sort'], CafeSort.distance);
  });

  testWidgets('the location prompt can be dismissed', (tester) async {
    await pumpExplore(tester, repo: FakeCafeRepository());

    await tester.tap(find.byKey(const Key('dismiss-location')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.locationPrompt), findsNothing);
  });

  testWidgets('the filter sheet limits the distance when the location is known', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);

    await pumpExplore(tester, repo: repo, location: FakeLocationService());

    await tester.tap(find.byKey(const Key('open-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('distance-3000')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('apply-filter')));
    await tester.pumpAndSettle();

    expect(repo.listCalls.last['maxDistanceM'], 3000);
  });

  testWidgets('without a location the distance options are disabled', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
    await pumpExplore(tester, repo: repo);

    await tester.tap(find.byKey(const Key('open-filter')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.distanceNeedsLocation), findsOneWidget);

    await tester.tap(find.byKey(const Key('distance-3000')));
    await tester.tap(find.byKey(const Key('apply-filter')));
    await tester.pumpAndSettle();

    expect(repo.listCalls.last['maxDistanceM'], isNull);
  });

  testWidgets('scrolling to the end loads the next page', (tester) async {
    final first = CafePage(
      items: [for (var i = 1; i <= 20; i++) makeCafe(i)],
      currentPage: 1,
      lastPage: 2,
      total: 22,
    );
    final second = CafePage(
      items: [makeCafe(21), makeCafe(22)],
      currentPage: 2,
      lastPage: 2,
      total: 22,
    );
    final repo = FakeCafeRepository(pages: [first, second]);

    await pumpExplore(tester, repo: repo);

    await tester.scrollUntilVisible(
      find.text('Cafe 22'),
      500,
      scrollable: find.byType(Scrollable).first,
    );

    expect(repo.listCalls.map((call) => call['page']), [1, 2]);
    expect(find.text('Cafe 22'), findsOneWidget);
  });

  testWidgets('the location button asks for permission and reads the position', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1, distance: 450)])]);
    final location = FakeLocationService(
      currentStatus: LocationStatus.denied,
      requestResult: LocationStatus.granted,
    );

    await pumpExplore(tester, repo: repo, location: location);
    expect(find.byIcon(Icons.location_off), findsOneWidget);

    await tester.tap(find.byKey(const Key('location-button')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.my_location), findsOneWidget);
    expect(repo.listCalls.last['latitude'], -6.5950);
  });

  testWidgets('the location button still works after the prompt was dismissed', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
    final location = FakeLocationService(
      currentStatus: LocationStatus.denied,
      requestResult: LocationStatus.granted,
    );

    await pumpExplore(tester, repo: repo, location: location);
    await tester.tap(find.byKey(const Key('dismiss-location')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.locationPrompt), findsNothing);

    await tester.tap(find.byKey(const Key('location-button')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.my_location), findsOneWidget);
  });

  testWidgets('turning the phone location on removes the warning and adds distances',
      (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1, distance: 450)])]);
    final location = FakeLocationService(currentStatus: LocationStatus.serviceDisabled);

    await pumpExplore(tester, repo: repo, location: location);
    expect(find.text(AppStrings.locationOff), findsOneWidget);

    location.currentStatus = LocationStatus.granted;
    location.emitServiceChange(true);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.locationOff), findsNothing);
    expect(repo.listCalls.last['latitude'], -6.5950);
  });

  testWidgets('coming back to the app re-checks the location', (tester) async {
    final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
    final location = FakeLocationService(currentStatus: LocationStatus.deniedForever);

    await pumpExplore(tester, repo: repo, location: location);
    expect(find.text(AppStrings.locationBlocked), findsOneWidget);

    // The user grants permission in the phone's app settings and returns.
    location.currentStatus = LocationStatus.granted;
    // A phone always passes through "inactive" when leaving and returning.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.locationBlocked), findsNothing);
    expect(repo.listCalls.last['latitude'], -6.5950);
  });

  group('the rating filter', () {
    Future<void> openFilter(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('open-filter')));
      await tester.pumpAndSettle();
    }

    Future<void> chooseRating(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key('rating-$key')));
      await tester.pumpAndSettle();
    }

    Future<void> apply(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('apply-filter')));
      await tester.pumpAndSettle();
    }

    testWidgets('the sheet offers 3+, 4+ and 4,5+ next to "Semua"', (tester) async {
      await pumpExplore(tester, repo: FakeCafeRepository(pages: [onePage([makeCafe(1)])]));

      await openFilter(tester);

      expect(find.text(AppStrings.minRating), findsOneWidget);
      expect(find.byKey(const Key('rating-all')), findsOneWidget);
      expect(find.text('\u2605 3+'), findsOneWidget);
      expect(find.text('\u2605 4+'), findsOneWidget);
      expect(find.text('\u2605 4,5+'), findsOneWidget);
    });

    testWidgets('a chosen minimum is sent to the list', (tester) async {
      final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
      await pumpExplore(tester, repo: repo);
      expect(repo.listCalls.last['minRating'], isNull);

      await openFilter(tester);
      await chooseRating(tester, '4');
      await apply(tester);

      expect(repo.listCalls.last['minRating'], 4.0);
    });

    testWidgets('4,5+ is sent as 4.5', (tester) async {
      final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
      await pumpExplore(tester, repo: repo);

      await openFilter(tester);
      await chooseRating(tester, '4.5');
      await apply(tester);

      expect(repo.listCalls.last['minRating'], 4.5);
    });

    testWidgets('it works without a location, and the list loads only once', (tester) async {
      final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
      await pumpExplore(tester, repo: repo);
      final callsBefore = repo.listCalls.length;

      await openFilter(tester);
      await chooseRating(tester, '3');
      await apply(tester);

      expect(repo.listCalls.last['minRating'], 3.0);
      expect(repo.listCalls.last['maxDistanceM'], isNull);
      expect(repo.listCalls.length, callsBefore + 1);
    });

    testWidgets('it explains that places without reviews are left out', (tester) async {
      await pumpExplore(tester, repo: FakeCafeRepository(pages: [onePage([makeCafe(1)])]));

      await openFilter(tester);
      expect(find.text(AppStrings.ratingFilterNote), findsNothing);

      await chooseRating(tester, '4');
      expect(find.text(AppStrings.ratingFilterNote), findsOneWidget);

      await chooseRating(tester, 'all');
      expect(find.text(AppStrings.ratingFilterNote), findsNothing);
    });

    testWidgets('the sheet opens with the minimum chosen earlier, and reset clears it', (tester) async {
      final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
      await pumpExplore(tester, repo: repo);

      await openFilter(tester);
      await chooseRating(tester, '4');
      await apply(tester);

      await openFilter(tester);
      expect(find.text(AppStrings.ratingFilterNote), findsOneWidget);

      await tester.tap(find.byKey(const Key('reset-filter')));
      await tester.pumpAndSettle();
      await apply(tester);

      expect(repo.listCalls.last['minRating'], isNull);
    });

    testWidgets('the filter button shows a dot while a limit is on', (tester) async {
      final repo = FakeCafeRepository(pages: [onePage([makeCafe(1)])]);
      await pumpExplore(tester, repo: repo);
      expect(find.byKey(const Key('filter-active')), findsNothing);

      await openFilter(tester);
      await chooseRating(tester, '4');
      await apply(tester);
      expect(find.byKey(const Key('filter-active')), findsOneWidget);

      await openFilter(tester);
      await tester.tap(find.byKey(const Key('reset-filter')));
      await tester.pumpAndSettle();
      await apply(tester);
      expect(find.byKey(const Key('filter-active')), findsNothing);
    });

    testWidgets('when no place passes, the message says so and the filter can be removed', (tester) async {
      // A repository with no pages has no cafes at all.
      final repo = FakeCafeRepository();
      await pumpExplore(tester, repo: repo);
      expect(find.text(AppStrings.emptyTitle), findsOneWidget);
      expect(find.byKey(const Key('clear-rating-filter')), findsNothing);

      await openFilter(tester);
      await chooseRating(tester, '4');
      await apply(tester);

      expect(find.text(AppStrings.emptyRatingTitle), findsOneWidget);
      expect(find.text(AppStrings.emptyRatingBody), findsOneWidget);
      expect(find.text(AppStrings.emptyTitle), findsNothing);

      await tester.tap(find.byKey(const Key('clear-rating-filter')));
      await tester.pumpAndSettle();

      expect(repo.listCalls.last['minRating'], isNull);
      expect(find.text(AppStrings.emptyTitle), findsOneWidget);
      expect(find.byKey(const Key('filter-active')), findsNothing);
    });
  });
}
