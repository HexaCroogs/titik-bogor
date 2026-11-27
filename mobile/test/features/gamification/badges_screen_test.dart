import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/gamification/data/gamification_models.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';

import '../../helpers/fakes.dart';

/// Starts the app signed in and opens the Badge tab.
Future<void> openBadges(
  WidgetTester tester, {
  required FakeGamificationRepository gamification,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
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

  await tester.tap(find.byKey(const Key('nav-2')));
  await tester.pumpAndSettle();
}

FakeGamificationRepository threeBadges() {
  return FakeGamificationRepository(
    collection: BadgeCollection(
      earned: 1,
      total: 3,
      badges: [
        badgeInfo(
          'first_checkin',
          name: 'Check-in Pertama',
          earned: true,
          current: 1,
          target: 1,
          earnedAt: DateTime.utc(2026, 11, 10, 3),
        ),
        badgeInfo('coffee_lover', name: 'Penikmat Kopi', current: 3),
        badgeInfo('top_10', name: 'Top 10'),
      ],
    ),
  );
}

void main() {
  testWidgets('shows the heading, the count and every badge', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    expect(find.text(AppStrings.badgesTitle), findsOneWidget);
    expect(find.text(AppStrings.badgesCollected(1, 3)), findsOneWidget);
    expect(find.text('Check-in Pertama'), findsOneWidget);
    expect(find.text('Penikmat Kopi'), findsOneWidget);
    expect(find.text('Top 10'), findsOneWidget);
  });

  testWidgets('an earned badge has the chip, a locked one has progress', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    expect(find.text(AppStrings.earnedChip), findsOneWidget);

    // Locked with a counter: a progress bar and no chip.
    expect(find.byKey(const Key('progress-coffee_lover')), findsOneWidget);
    expect(find.byKey(const Key('progress-first_checkin')), findsNothing);

    // Locked without a counter: a "not earned yet" label instead of a bar.
    expect(find.text(AppStrings.lockedChip), findsOneWidget);
    expect(find.byKey(const Key('progress-top_10')), findsNothing);
  });

  testWidgets('the progress bar fills to the right share', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    final bar = tester.widget<FractionallySizedBox>(
      find.descendant(
        of: find.byKey(const Key('progress-coffee_lover')),
        matching: find.byType(FractionallySizedBox),
      ),
    );

    // 3 of 5.
    expect(bar.widthFactor, closeTo(0.6, 0.001));
  });

  testWidgets('locked badges are dimmed', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    double opacityOf(String code) {
      return tester
          .widget<Opacity>(
            find.ancestor(of: find.byKey(Key('badge-$code')), matching: find.byType(Opacity)).first,
          )
          .opacity;
    }

    expect(opacityOf('first_checkin'), 1);
    expect(opacityOf('coffee_lover'), closeTo(0.6, 0.001));
  });

  testWidgets('tapping an earned badge shows when it was earned', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    await tester.tap(find.byKey(const Key('badge-first_checkin')));
    await tester.pumpAndSettle();

    final sheet = find.byKey(const Key('badge-sheet'));
    expect(sheet, findsOneWidget);
    expect(find.text(AppStrings.earnedOn('10 Nov 2026')), findsOneWidget);

    // The description is also on the card behind the sheet, so look inside the sheet.
    expect(
      find.descendant(of: sheet, matching: find.text('Deskripsi first_checkin')),
      findsOneWidget,
    );
  });

  testWidgets('tapping a locked badge shows the progress', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    await tester.tap(find.byKey(const Key('badge-coffee_lover')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.badgeProgress(3, 5)), findsOneWidget);
  });

  testWidgets('the sheet can be closed', (tester) async {
    await openBadges(tester, gamification: threeBadges());

    await tester.tap(find.byKey(const Key('badge-top_10')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('badge-sheet-close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('badge-sheet')), findsNothing);
  });

  testWidgets('earned badges come first, the newest on top, then the locked ones', (tester) async {
    final gamification = FakeGamificationRepository(
      collection: BadgeCollection(
        earned: 2,
        total: 4,
        badges: [
          badgeInfo(
            'first_checkin',
            name: 'Check-in Pertama',
            earned: true,
            current: 1,
            target: 1,
            earnedAt: DateTime.utc(2026, 11, 10, 3),
          ),
          badgeInfo('coffee_lover', name: 'Penikmat Kopi', current: 3),
          badgeInfo('top_10', name: 'Top 10'),
          // Last in the server order, but earned most recently.
          badgeInfo(
            'reviewer',
            name: 'Pengulas',
            earned: true,
            current: 3,
            target: 3,
            earnedAt: DateTime.utc(2026, 11, 26, 3),
          ),
        ],
      ),
    );

    await openBadges(tester, gamification: gamification);

    // The grid reads row by row, left to right.
    final positions = {
      for (final code in ['first_checkin', 'coffee_lover', 'top_10', 'reviewer'])
        code: tester.getTopLeft(find.byKey(Key('badge-$code'))),
    };
    final shown = positions.keys.toList()
      ..sort((a, b) {
        final byRow = positions[a]!.dy.compareTo(positions[b]!.dy);

        return byRow != 0 ? byRow : positions[a]!.dx.compareTo(positions[b]!.dx);
      });

    expect(shown, ['reviewer', 'first_checkin', 'coffee_lover', 'top_10']);
  });

  testWidgets('pulling down refreshes the badges', (tester) async {
    final gamification = threeBadges();
    await openBadges(tester, gamification: gamification);
    expect(gamification.badgeCalls, 1);

    // The test screen is 2400 tall, and the pull needed to trigger a refresh grows with the
    // height of the list, so drag well past it.
    await tester.drag(find.byKey(const Key('badges-list')), const Offset(0, 1000));
    await tester.pumpAndSettle();

    expect(gamification.badgeCalls, 2);
  });
}
