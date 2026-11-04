import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/profile/data/profile_repository.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';

import '../../helpers/fakes.dart';

/// Starts the app signed in and opens the profile screen.
Future<void> openProfile(WidgetTester tester, {FakeProfileRepository? profile}) async {
  // A tall surface so every part of the profile screen is visible.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(profile ?? FakeProfileRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('go-profile')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the account details', (tester) async {
    await openProfile(tester);

    expect(find.text('test@example.com'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);
  });

  testWidgets('saving the profile updates the displayed name', (tester) async {
    await openProfile(tester);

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
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('shows the server error when the username is taken', (tester) async {
    await openProfile(
      tester,
      profile: FakeProfileRepository(
        updateError: const ApiError(
          message: 'The given data was invalid.',
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'username': ['The username has already been taken.'],
          },
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(find.text('The username has already been taken.'), findsOneWidget);
  });

  testWidgets('changing the password shows a confirmation', (tester) async {
    await openProfile(tester);

    await tester.enterText(find.byKey(const Key('current-password')), 'old-pass-123');
    await tester.enterText(find.byKey(const Key('new-password')), 'brand-new-pass-1');
    await tester.tap(find.byKey(const Key('password-save')));
    await tester.pumpAndSettle();

    expect(
      find.text('Password changed. Your other devices were signed out.'),
      findsOneWidget,
    );
  });

  testWidgets('a wrong current password shows the server message', (tester) async {
    await openProfile(
      tester,
      profile: FakeProfileRepository(
        passwordError: const ApiError(
          message: 'The given data was invalid.',
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'current_password': ['The password is incorrect.'],
          },
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('current-password')), 'wrong-pass-123');
    await tester.enterText(find.byKey(const Key('new-password')), 'brand-new-pass-1');
    await tester.tap(find.byKey(const Key('password-save')));
    await tester.pumpAndSettle();

    expect(find.text('The password is incorrect.'), findsOneWidget);
  });

  testWidgets('deleting the account signs the user out', (tester) async {
    await openProfile(tester);

    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pumpAndSettle();
    expect(find.text('Delete account?'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('dialog-password')), 'secret-pass-123');
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();

    // Back on the login screen, with the dialog gone.
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(find.text('Delete account?'), findsNothing);
  });

  testWidgets('a wrong password keeps the account and the dialog open', (tester) async {
    await openProfile(
      tester,
      profile: FakeProfileRepository(
        deleteError: const ApiError(
          message: 'The given data was invalid.',
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'password': ['The password is incorrect.'],
          },
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('dialog-password')), 'wrong-pass-123');
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();

    expect(find.text('The password is incorrect.'), findsOneWidget);
    expect(find.text('Delete account?'), findsOneWidget);
  });
}
