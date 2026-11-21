import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import '../../helpers/fakes.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';

Future<void> pumpApp(
  WidgetTester tester, {
  InMemoryTokenStorage? storage,
  FakeAuthRepository? repository,
}) async {
  // A tall surface so every form field is visible without scrolling.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(storage ?? InMemoryTokenStorage()),
        authRepositoryProvider.overrideWithValue(repository ?? FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(FakeCafeRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
        checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> fillLogin(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('email')), 'test@example.com');
  await tester.enterText(find.byKey(const Key('password')), 'secret-pass-123');
}

void main() {
  testWidgets('shows the login screen when signed out', (tester) async {
    await pumpApp(tester);

    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(find.text(AppStrings.exploreTitle), findsNothing);
  });

  testWidgets('the login screen follows the design copy', (tester) async {
    await pumpApp(tester);

    expect(find.text(AppStrings.loginTitle), findsOneWidget);
    expect(find.text(AppStrings.loginEyebrow.toUpperCase()), findsOneWidget);
    expect(find.text(AppStrings.loginButton), findsOneWidget);
  });

  testWidgets('restores a stored session and shows the home screen', (tester) async {
    await pumpApp(tester, storage: InMemoryTokenStorage('stored-token'));

    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
  });

  testWidgets('logging in opens the home screen', (tester) async {
    await pumpApp(tester);

    await fillLogin(tester);
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
  });

  testWidgets('shows the server message when the login fails', (tester) async {
    await pumpApp(
      tester,
      repository: FakeAuthRepository(
        loginError: const ApiError(
          message: 'The email or password is incorrect.',
          code: 'INVALID_CREDENTIALS',
          statusCode: 401,
        ),
      ),
    );

    await fillLogin(tester);
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();

    expect(find.text('The email or password is incorrect.'), findsOneWidget);
    expect(find.text(AppStrings.exploreTitle), findsNothing);
  });

  testWidgets('asks for required fields before calling the server', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.fieldRequired), findsNWidgets(2));
  });

  testWidgets('registering shows field errors from the server', (tester) async {
    await pumpApp(
      tester,
      repository: FakeAuthRepository(
        registerError: const ApiError(
          message: 'The given data was invalid.',
          code: 'VALIDATION_FAILED',
          statusCode: 422,
          fieldErrors: {
            'username': ['The username has already been taken.'],
          },
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('go-register')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('name')), 'Test User');
    await tester.enterText(find.byKey(const Key('username')), 'taken_name');
    await tester.enterText(find.byKey(const Key('email')), 'test@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'secret-pass-123');
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();

    expect(find.text('The username has already been taken.'), findsOneWidget);
  });

  testWidgets('logging out returns to the login screen', (tester) async {
    await pumpApp(tester, storage: InMemoryTokenStorage('stored-token'));
    expect(find.text(AppStrings.exploreTitle), findsOneWidget);

    await tester.tap(find.byKey(const Key('go-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('segment-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(find.text(AppStrings.exploreTitle), findsNothing);
  });

  testWidgets('offers a retry when the server cannot be reached at startup', (tester) async {
    await pumpApp(
      tester,
      storage: InMemoryTokenStorage('stored-token'),
      repository: FakeAuthRepository(
        meError: const ApiError(message: 'Cannot reach the server.', code: 'NETWORK_ERROR'),
      ),
    );

    expect(find.text('Cannot reach the server.'), findsOneWidget);
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
  });
}
