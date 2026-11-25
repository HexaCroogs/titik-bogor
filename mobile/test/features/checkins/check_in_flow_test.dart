import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';

import '../../helpers/fakes.dart';

CafeDetail detailWithRules({bool checkedInToday = false, int? distanceM}) {
  return CafeDetail(
    id: 1,
    name: 'Kopi Detail',
    category: const CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
    address: 'Jalan Raya Pajajaran',
    latitude: -6.5953,
    longitude: 106.7948,
    ratingAvg: 0,
    ratingCount: 0,
    distanceM: distanceM,
    checkIn: CheckInRules(radiusM: 100, points: 10, checkedInToday: checkedInToday),
  );
}

ApiError refusal(String code, {Map<String, dynamic> details = const {}}) {
  return ApiError(message: 'refused', code: code, statusCode: 422, details: details);
}

typedef Fakes = ({
  FakeCafeRepository cafes,
  FakeCheckInRepository checkIns,
  FakeAuthRepository auth,
  FakeLocationService location,
});

/// Starts the app and opens the detail of the one cafe in the list.
Future<Fakes> openDetail(
  WidgetTester tester, {
  CafeDetail? detail,
  List<Object>? outcomes,
  FakeLocationService? location,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final fakes = (
    cafes: FakeCafeRepository(
      pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
      details: {1: detail ?? detailWithRules()},
    ),
    checkIns: FakeCheckInRepository(outcomes: outcomes),
    auth: FakeAuthRepository(),
    location: location ?? FakeLocationService(),
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(fakes.auth),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(fakes.cafes),
        checkInRepositoryProvider.overrideWithValue(fakes.checkIns),
        locationServiceProvider.overrideWithValue(fakes.location),
        gamificationRepositoryProvider.overrideWithValue(FakeGamificationRepository()),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Kopi Satu'));
  await tester.pumpAndSettle();

  return fakes;
}

Future<void> tapCheckIn(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('check-in')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the detail shows the check-in button and the points box', (tester) async {
    await openDetail(tester);

    expect(find.byKey(const Key('check-in')), findsOneWidget);
    expect(find.text(AppStrings.checkInHere), findsOneWidget);
    expect(find.byKey(const Key('points-stat')), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text(AppStrings.checkInPointsLabel), findsOneWidget);
  });

  testWidgets('after checking in today the button is switched off', (tester) async {
    await openDetail(tester, detail: detailWithRules(checkedInToday: true));

    expect(find.text(AppStrings.checkedInToday), findsOneWidget);

    await tester.tap(find.byKey(const Key('check-in')), warnIfMissed: false);
    await tester.pumpAndSettle();

    // Nothing opened: we are still on the detail screen.
    expect(find.text(AppStrings.detailTitle), findsOneWidget);
  });

  testWidgets('a user who is known to be too far sees a heads-up', (tester) async {
    await openDetail(tester, detail: detailWithRules(distanceM: 320));

    expect(find.byKey(const Key('too-far-hint')), findsOneWidget);
    expect(find.text(AppStrings.checkInHint('320 m', 100)), findsOneWidget);
  });

  testWidgets('a user who is close sees no heads-up', (tester) async {
    await openDetail(tester, detail: detailWithRules(distanceM: 40));

    expect(find.byKey(const Key('too-far-hint')), findsNothing);
  });

  testWidgets('a successful check-in celebrates and refreshes the app', (tester) async {
    final fakes = await openDetail(
      tester,
      outcomes: [sampleCheckInResult(total: 10)],
    );
    final detailCallsBefore = fakes.cafes.detailCalls.length;
    final userLoadsBefore = fakes.auth.meCalls;

    await tapCheckIn(tester);

    expect(find.text(AppStrings.checkInSuccessLabel.toUpperCase()), findsOneWidget);
    expect(find.text(AppStrings.checkInSuccessTitle(10)), findsOneWidget);
    expect(find.text(AppStrings.checkInSuccessBody('Kopi Detail', 10)), findsOneWidget);
    expect(find.byKey(const Key('confetti')), findsOneWidget);

    // The server got the reading, and it was a fresh one.
    expect(fakes.checkIns.cafeIds, [1]);
    expect(fakes.checkIns.locations.single.latitude, -6.5950);
    expect(fakes.location.lastAllowCached, isFalse);

    // The cafe, the history and the user's totals were reloaded.
    expect(fakes.cafes.detailCalls.length, greaterThan(detailCallsBefore));
    expect(fakes.auth.meCalls, greaterThan(userLoadsBefore));
  });

  testWidgets('going back from the result returns to the detail', (tester) async {
    await openDetail(tester);

    await tapCheckIn(tester);
    await tester.tap(find.byKey(const Key('check-in-back')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.detailTitle), findsOneWidget);
  });

  testWidgets('too far: says how far and what the limit is, and can be retried', (tester) async {
    await openDetail(
      tester,
      outcomes: [
        refusal('CHECKIN_OUT_OF_RANGE', details: {'distance_m': 320, 'radius_m': 100}),
        sampleCheckInResult(),
      ],
    );

    await tapCheckIn(tester);

    expect(find.text(AppStrings.tooFarTitle), findsOneWidget);
    expect(find.text(AppStrings.tooFarBody('Kopi Detail', '320 m', 100)), findsOneWidget);
    expect(find.byKey(const Key('confetti')), findsNothing);

    await tester.tap(find.byKey(const Key('check-in-retry')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.checkInSuccessTitle(10)), findsOneWidget);
  });

  testWidgets('already checked in today: explains, and offers no retry', (tester) async {
    await openDetail(tester, outcomes: [refusal('ALREADY_CHECKED_IN')]);

    await tapCheckIn(tester);

    expect(find.text(AppStrings.alreadyTitle), findsOneWidget);
    expect(find.text(AppStrings.alreadyBody('Kopi Detail')), findsOneWidget);
    expect(find.byKey(const Key('check-in-retry')), findsNothing);
    expect(find.byKey(const Key('check-in-back')), findsOneWidget);
  });

  group('each refusal has its own explanation', () {
    final cases = <(String, String)>[
      ('CHECKIN_STALE_LOCATION', AppStrings.staleTitle),
      ('CHECKIN_ACCURACY_TOO_LOW', AppStrings.weakGpsTitle),
      ('CHECKIN_MOCK_LOCATION', AppStrings.mockTitle),
      ('NOT_FOUND', AppStrings.notFoundTitle),
      ('TOO_MANY_REQUESTS', AppStrings.rateLimitTitle),
      ('NETWORK_ERROR', AppStrings.offlineTitle),
      ('SOMETHING_NEW', AppStrings.checkInErrorTitle),
    ];

    for (final (code, title) in cases) {
      testWidgets(code, (tester) async {
        await openDetail(tester, outcomes: [refusal(code)]);

        await tapCheckIn(tester);

        expect(find.text(title), findsOneWidget);
      });
    }
  });

  testWidgets('without location permission nothing is sent to the server', (tester) async {
    final fakes = await openDetail(
      tester,
      location: FakeLocationService(
        currentStatus: LocationStatus.granted,
        requestResult: LocationStatus.denied,
      ),
    );

    await tapCheckIn(tester);

    expect(find.text(AppStrings.noLocationTitle), findsOneWidget);
    expect(find.text(AppStrings.noPermissionBody), findsOneWidget);
    expect(fakes.checkIns.cafeIds, isEmpty);
  });

  testWidgets('a permanently denied permission offers the settings', (tester) async {
    await openDetail(
      tester,
      location: FakeLocationService(
        currentStatus: LocationStatus.granted,
        requestResult: LocationStatus.deniedForever,
      ),
    );

    await tapCheckIn(tester);

    expect(find.text(AppStrings.blockedBody), findsOneWidget);
    expect(find.byKey(const Key('check-in-settings')), findsOneWidget);
  });

  testWidgets('a switched-off location offers to turn it on', (tester) async {
    await openDetail(
      tester,
      location: FakeLocationService(
        currentStatus: LocationStatus.granted,
        requestResult: LocationStatus.serviceDisabled,
      ),
    );

    await tapCheckIn(tester);

    expect(find.text(AppStrings.locationOffBody), findsOneWidget);
    expect(find.text(AppStrings.turnOnLocation), findsOneWidget);
  });

  testWidgets('a GPS reading that takes too long is explained', (tester) async {
    final fakes = await openDetail(
      tester,
      location: FakeLocationService(failure: const LocationException('timeout')),
    );

    await tapCheckIn(tester);

    expect(find.text(AppStrings.noLocationTitle), findsOneWidget);
    expect(find.text(AppStrings.timeoutBody), findsOneWidget);
    expect(fakes.checkIns.cafeIds, isEmpty);
  });

  testWidgets('"Cari tempat lain" goes back to exploring', (tester) async {
    await openDetail(tester, outcomes: [refusal('CHECKIN_ACCURACY_TOO_LOW')]);

    await tapCheckIn(tester);
    await tester.tap(find.byKey(const Key('check-in-elsewhere')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
  });

  group('rewards on the success screen', () {
    const badge = BadgeSummary(
      id: 2,
      code: 'coffee_lover',
      name: 'Penikmat Kopi',
      description: '5 check-in',
      icon: '\u{1F525}',
    );

    testWidgets('a new badge and the rank change are shown', (tester) async {
      await openDetail(
        tester,
        outcomes: [sampleCheckInResult(rankBefore: 42, rankAfter: 39, newBadges: [badge])],
      );

      await tapCheckIn(tester);

      expect(find.byKey(const Key('new-badge-coffee_lover')), findsOneWidget);
      expect(find.text(AppStrings.newBadge('Penikmat Kopi')), findsOneWidget);
      expect(find.text('5 check-in'), findsOneWidget);
      expect(find.byKey(const Key('rank-card')), findsOneWidget);
      expect(find.text(AppStrings.yourRank), findsOneWidget);
      expect(find.text('#42 \u2192 #39'), findsOneWidget);
    });

    testWidgets('the first time on the board shows just the new rank', (tester) async {
      await openDetail(tester, outcomes: [sampleCheckInResult(rankBefore: null, rankAfter: 1)]);

      await tapCheckIn(tester);

      expect(find.text('#1'), findsOneWidget);
      expect(find.byKey(const Key('new-badge-coffee_lover')), findsNothing);
    });

    testWidgets('an unchanged rank is shown once', (tester) async {
      await openDetail(tester, outcomes: [sampleCheckInResult(rankBefore: 3, rankAfter: 3)]);

      await tapCheckIn(tester);

      expect(find.text('#3'), findsOneWidget);
    });

    testWidgets('without a rank there is no rank card', (tester) async {
      await openDetail(tester, outcomes: [sampleCheckInResult()]);

      await tapCheckIn(tester);

      expect(find.byKey(const Key('rank-card')), findsNothing);
    });

    testWidgets('"Lihat badge" opens the badge tab', (tester) async {
      await openDetail(tester, outcomes: [sampleCheckInResult(newBadges: [badge])]);

      await tapCheckIn(tester);
      await tester.tap(find.byKey(const Key('check-in-badges')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.badgesTitle), findsOneWidget);
    });
  });
}
