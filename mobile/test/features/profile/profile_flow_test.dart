import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_models.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/profile/data/profile_repository.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';

import '../../helpers/fakes.dart';

/// Starts the app signed in and opens the profile tab (which shows the history first).
Future<void> openProfile(
  WidgetTester tester, {
  FakeProfileRepository? profile,
  FakeCheckInRepository? checkIns,
  AppUser user = testUser,
}) async {
  // A tall surface so every part of the profile screen is visible.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(user: user)),
        profileRepositoryProvider.overrideWithValue(profile ?? FakeProfileRepository()),
        checkInRepositoryProvider.overrideWithValue(checkIns ?? FakeCheckInRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(FakeCafeRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('go-profile')));
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, int index) async {
  await tester.tap(find.byKey(Key('segment-$index')));
  await tester.pumpAndSettle();
}

Future<void> openEditTab(WidgetTester tester) => openTab(tester, 1);

Future<void> openSecurityTab(WidgetTester tester) => openTab(tester, 2);

const _invalid = 'The given data was invalid.';

/// A user who is ranked and has earned some badges.
const rankedUser = AppUser(
  id: 1,
  name: 'Test User',
  username: 'test_user',
  email: 'test@example.com',
  role: 'user',
  totalPoints: 120,
  totalCheckins: 12,
  rank: 42,
  badgesCount: 3,
);

void main() {
  testWidgets('shows the profile card, stats and tabs', (tester) async {
    await openProfile(tester);

    final header = find.byKey(const Key('profile-header'));
    expect(find.descendant(of: header, matching: find.text('Test User')), findsOneWidget);
    expect(find.descendant(of: header, matching: find.text('@test_user')), findsOneWidget);
    expect(find.text(AppStrings.statPoints), findsOneWidget);
    expect(find.text(AppStrings.statCheckins), findsOneWidget);
    expect(find.text(AppStrings.tabHistory), findsOneWidget);
    expect(find.text(AppStrings.tabEdit), findsOneWidget);
    expect(find.text(AppStrings.tabSecurity), findsOneWidget);
  });

  testWidgets('shows the rank and the number of badges', (tester) async {
    await openProfile(tester, user: rankedUser);

    // The bottom navigation also says "Peringkat" and "Badge", so look inside the cards.
    expect(
      find.descendant(
        of: find.byKey(const Key('stat-rank')),
        matching: find.text(AppStrings.statRank),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('stat-badges')),
        matching: find.text(AppStrings.statBadges),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key('stat-rank')), matching: find.text('#42')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key('stat-badges')), matching: find.text('3')),
      findsOneWidget,
    );
  });

  testWidgets('shows a dash for the rank until the user is ranked', (tester) async {
    await openProfile(tester);

    expect(
      find.descendant(of: find.byKey(const Key('stat-rank')), matching: find.text('\u2013')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key('stat-badges')), matching: find.text('0')),
      findsOneWidget,
    );
  });

  testWidgets('the history tab comes first and lists the check-ins', (tester) async {
    final checkIns = FakeCheckInRepository(
      historyPages: [
        CheckInPage(
          items: [
            makeEntry(2, name: 'Bean Spot', date: isoDay()),
            makeEntry(1, name: 'Kopi Satu', date: isoDay(daysAgo: 1)),
          ],
          currentPage: 1,
          lastPage: 1,
          total: 2,
        ),
      ],
    );

    await openProfile(tester, checkIns: checkIns);

    expect(find.text('Bean Spot'), findsOneWidget);
    expect(find.text('Kopi Satu'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Kemarin'), findsOneWidget);
    expect(find.text('+10'), findsNWidgets(2));
    expect(find.byKey(const Key('profile-name')), findsNothing);
  });

  testWidgets('an empty history explains how to earn points', (tester) async {
    await openProfile(tester);

    expect(find.text(AppStrings.historyEmpty), findsOneWidget);
  });

  testWidgets('more history can be loaded', (tester) async {
    final checkIns = FakeCheckInRepository(
      historyPages: [
        CheckInPage(
          items: [makeEntry(2, name: 'Bean Spot', date: isoDay())],
          currentPage: 1,
          lastPage: 2,
          total: 2,
        ),
        CheckInPage(
          items: [makeEntry(1, name: 'Kopi Satu', date: isoDay(daysAgo: 3))],
          currentPage: 2,
          lastPage: 2,
          total: 2,
        ),
      ],
    );

    await openProfile(tester, checkIns: checkIns);
    expect(find.text('Kopi Satu'), findsNothing);

    await tester.tap(find.byKey(const Key('history-more')));
    await tester.pumpAndSettle();

    expect(find.text('Bean Spot'), findsOneWidget);
    expect(find.text('Kopi Satu'), findsOneWidget);
    expect(find.byKey(const Key('history-more')), findsNothing);
  });

  testWidgets('switching tabs swaps the content', (tester) async {
    await openProfile(tester);

    await openEditTab(tester);
    expect(find.byKey(const Key('profile-name')), findsOneWidget);
    expect(find.byKey(const Key('current-password')), findsNothing);

    await openSecurityTab(tester);
    expect(find.byKey(const Key('current-password')), findsOneWidget);
    expect(find.byKey(const Key('profile-name')), findsNothing);
  });

  testWidgets('saving the profile updates the displayed name', (tester) async {
    await openProfile(tester);
    await openEditTab(tester);

    await tester.enterText(find.byKey(const Key('profile-name')), 'New Name');
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('profile-header')),
        matching: find.text('New Name'),
      ),
      findsOneWidget,
    );
    expect(find.text(AppStrings.profileSaved), findsOneWidget);
  });

  testWidgets('shows the server error when the username is taken', (tester) async {
    await openProfile(
      tester,
      profile: FakeProfileRepository(
        updateError: const ApiError(
          message: _invalid,
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'username': ['The username has already been taken.'],
          },
        ),
      ),
    );
    await openEditTab(tester);

    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(find.text('The username has already been taken.'), findsOneWidget);
  });

  testWidgets('changing the password shows a confirmation', (tester) async {
    await openProfile(tester);
    await openSecurityTab(tester);

    await tester.enterText(find.byKey(const Key('current-password')), 'old-pass-123');
    await tester.enterText(find.byKey(const Key('new-password')), 'brand-new-pass-1');
    await tester.tap(find.byKey(const Key('password-save')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.passwordChanged), findsOneWidget);
  });

  testWidgets('a wrong current password shows the server message', (tester) async {
    await openProfile(
      tester,
      profile: FakeProfileRepository(
        passwordError: const ApiError(
          message: _invalid,
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'current_password': ['The password is incorrect.'],
          },
        ),
      ),
    );
    await openSecurityTab(tester);

    await tester.enterText(find.byKey(const Key('current-password')), 'wrong-pass-123');
    await tester.enterText(find.byKey(const Key('new-password')), 'brand-new-pass-1');
    await tester.tap(find.byKey(const Key('password-save')));
    await tester.pumpAndSettle();

    expect(find.text('The password is incorrect.'), findsOneWidget);
  });

  testWidgets('deleting the account signs the user out', (tester) async {
    await openProfile(tester);
    await openSecurityTab(tester);

    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.deleteTitle), findsOneWidget);

    await tester.enterText(find.byKey(const Key('dialog-password')), 'secret-pass-123');
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();

    // Back on the login screen, with the sheet gone.
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(find.text(AppStrings.deleteTitle), findsNothing);
  });

  testWidgets('a wrong password keeps the account and the sheet open', (tester) async {
    await openProfile(
      tester,
      profile: FakeProfileRepository(
        deleteError: const ApiError(
          message: _invalid,
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'password': ['The password is incorrect.'],
          },
        ),
      ),
    );
    await openSecurityTab(tester);

    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('dialog-password')), 'wrong-pass-123');
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();

    expect(find.text('The password is incorrect.'), findsOneWidget);
    expect(find.text(AppStrings.deleteTitle), findsOneWidget);
  });

  testWidgets('cancelling the sheet keeps the user signed in', (tester) async {
    await openProfile(tester);
    await openSecurityTab(tester);

    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cancel-delete')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.deleteTitle), findsNothing);
    expect(find.byKey(const Key('current-password')), findsOneWidget);
  });

  testWidgets('logging out from the profile returns to login', (tester) async {
    await openProfile(tester);
    await openEditTab(tester);

    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('email')), findsOneWidget);
  });
}
