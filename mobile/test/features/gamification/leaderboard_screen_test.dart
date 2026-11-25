import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';

import '../../helpers/fakes.dart';

/// Starts the app signed in and opens the Peringkat tab.
Future<void> openLeaderboard(
  WidgetTester tester, {
  required FakeGamificationRepository gamification,
  AppUser user = testUser,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(user: user)),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(FakeCafeRepository()),
        gamificationRepositoryProvider.overrideWithValue(gamification),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('nav-1')));
  await tester.pumpAndSettle();
}

Leaderboard boardOf(List<LeaderboardEntry> entries, {LeaderboardMe? me, int? total, int size = 50}) {
  return Leaderboard(entries: entries, me: me, total: total ?? entries.length, size: size);
}

void main() {
  testWidgets('the tab shows the heading and the podium in the right order', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([
        rankEntry(1, 'ayu', 240),
        rankEntry(2, 'budi', 180),
        rankEntry(3, 'citra', 150),
      ]),
    );

    await openLeaderboard(tester, gamification: gamification);

    expect(find.text(AppStrings.leaderboardTitle), findsOneWidget);
    expect(find.text(AppStrings.leaderboardSubtitle), findsOneWidget);
    expect(find.byKey(const Key('podium')), findsOneWidget);

    // Second place on the left, first in the middle, third on the right.
    final second = tester.getCenter(find.byKey(const Key('podium-2'))).dx;
    final first = tester.getCenter(find.byKey(const Key('podium-1'))).dx;
    final third = tester.getCenter(find.byKey(const Key('podium-3'))).dx;
    expect(second, lessThan(first));
    expect(first, lessThan(third));

    expect(find.text('@ayu'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
  });

  testWidgets('the winner stands taller than the others', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([
        rankEntry(1, 'ayu', 240),
        rankEntry(2, 'budi', 180),
        rankEntry(3, 'citra', 150),
      ]),
    );

    await openLeaderboard(tester, gamification: gamification);

    final winner = tester.getSize(find.byKey(const Key('podium-1'))).height;
    final runnerUp = tester.getSize(find.byKey(const Key('podium-2'))).height;
    expect(winner, greaterThan(runnerUp));
  });

  testWidgets('fourth place and below are listed as rows', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([
        rankEntry(1, 'ayu', 240),
        rankEntry(2, 'budi', 180),
        rankEntry(3, 'citra', 150),
        rankEntry(4, 'dimas', 120),
        rankEntry(5, 'eka', 90),
      ]),
    );

    await openLeaderboard(tester, gamification: gamification);

    expect(find.byKey(const Key('row-4')), findsOneWidget);
    expect(find.byKey(const Key('row-5')), findsOneWidget);
    expect(find.text('@dimas'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.byKey(const Key('row-3')), findsNothing);
  });

  testWidgets('a board with fewer than three players still shows', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([rankEntry(1, 'ayu', 240)]),
    );

    await openLeaderboard(tester, gamification: gamification);

    expect(find.byKey(const Key('podium-1')), findsOneWidget);
    expect(find.byKey(const Key('podium-2')), findsNothing);
  });

  testWidgets('an empty board invites the first player', (tester) async {
    await openLeaderboard(tester, gamification: FakeGamificationRepository());

    expect(find.byKey(const Key('leaderboard-empty')), findsOneWidget);
    expect(find.text(AppStrings.leaderboardEmpty), findsOneWidget);
    expect(find.byKey(const Key('podium')), findsNothing);
  });

  testWidgets('inside the top 50 the position card says so', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf(
        [rankEntry(1, 'ayu', 240)],
        me: const LeaderboardMe(rank: 42, totalPoints: 27, totalCheckins: 3),
      ),
    );

    await openLeaderboard(tester, gamification: gamification);

    expect(find.byKey(const Key('my-position')), findsOneWidget);
    expect(find.text(AppStrings.yourPosition), findsOneWidget);
    expect(find.text('#42'), findsOneWidget);
    expect(find.text(AppStrings.inTop(50)), findsOneWidget);
  });

  testWidgets('outside the top 50 it says how far away the top is', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf(
        [rankEntry(1, 'ayu', 240)],
        me: const LeaderboardMe(rank: 57, totalPoints: 20, totalCheckins: 2),
        total: 80,
      ),
    );

    await openLeaderboard(tester, gamification: gamification);

    expect(find.text('#57'), findsOneWidget);
    expect(find.text(AppStrings.ranksToTop(7, 50)), findsOneWidget);
  });

  testWidgets('a player without points sees how to get ranked', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([rankEntry(1, 'ayu', 240)]),
    );

    await openLeaderboard(tester, gamification: gamification);

    expect(find.text(AppStrings.notRankedYet), findsOneWidget);
    expect(find.text('\u2013'), findsOneWidget);
  });

  testWidgets('a failed load can be retried', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([rankEntry(1, 'ayu', 240)]),
      failFirstBoard: true,
    );

    await openLeaderboard(tester, gamification: gamification);
    expect(find.text(AppStrings.leaderboardLoadError), findsOneWidget);

    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();

    expect(find.text('@ayu'), findsOneWidget);
    expect(find.text(AppStrings.leaderboardLoadError), findsNothing);
  });

  testWidgets('pulling down refreshes the board', (tester) async {
    final gamification = FakeGamificationRepository(
      board: boardOf([rankEntry(1, 'ayu', 240)]),
    );

    await openLeaderboard(tester, gamification: gamification);
    expect(gamification.leaderboardCalls, 1);

    // The test screen is 2400 tall, and the pull needed to trigger a refresh grows with the
    // height of the list, so drag well past it.
    await tester.drag(find.byKey(const Key('leaderboard-list')), const Offset(0, 1000));
    await tester.pumpAndSettle();

    expect(gamification.leaderboardCalls, 2);
  });
}
