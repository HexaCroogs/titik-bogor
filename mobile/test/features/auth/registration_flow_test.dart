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
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';

import '../../helpers/fakes.dart';
import '../../helpers/signup_fakes.dart';

Future<void> pumpApp(WidgetTester tester, FakeSignUpAuthRepository repository) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        authRepositoryProvider.overrideWithValue(repository),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(FakeCafeRepository()),
        checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Fills in the sign-up form and sends it, which lands on the code screen.
Future<void> signUp(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('go-register')));
  await tester.pumpAndSettle();

  await tester.enterText(find.byKey(const Key('name')), 'Test User');
  await tester.enterText(find.byKey(const Key('username')), 'test_user');
  await tester.enterText(find.byKey(const Key('email')), 'test@example.com');
  await tester.enterText(find.byKey(const Key('password')), 'secret-pass-123');
  await tester.tap(find.byKey(const Key('submit')));
  await tester.pumpAndSettle();
}

Future<void> enterCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byKey(const Key('code')), code);
  await tester.tap(find.byKey(const Key('submit')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sending the form opens the code screen, and nobody is signed in yet', (tester) async {
    await pumpApp(tester, FakeSignUpAuthRepository());
    await signUp(tester);

    expect(find.text(AppStrings.registerCodeBody('test@example.com')), findsOneWidget);
    expect(find.byKey(const Key('code')), findsOneWidget);
    expect(find.text(AppStrings.exploreTitle), findsNothing);
  });

  testWidgets('the right code creates the account and opens the app', (tester) async {
    final repository = FakeSignUpAuthRepository();
    await pumpApp(tester, repository);
    await signUp(tester);

    // People paste the code with a space in the middle.
    await enterCode(tester, '123 456');

    expect(repository.confirmed, [(email: 'test@example.com', code: '123456')]);
    expect(find.text(AppStrings.exploreTitle), findsOneWidget);
    expect(find.text(AppStrings.accountCreated), findsOneWidget);
  });

  testWidgets('a wrong code shows the server message and nothing is created', (tester) async {
    final repository = FakeSignUpAuthRepository(
      confirmError: const ApiError(
        message: 'Kode salah atau sudah kedaluwarsa.',
        code: 'INVALID_CODE',
        statusCode: 422,
      ),
    );
    await pumpApp(tester, repository);
    await signUp(tester);

    await enterCode(tester, '123456');

    expect(find.text('Kode salah atau sudah kedaluwarsa.'), findsOneWidget);
    expect(find.byKey(const Key('code')), findsOneWidget);
    expect(find.text(AppStrings.exploreTitle), findsNothing);
  });

  testWidgets('a code that is not six digits is refused before asking the server', (tester) async {
    final repository = FakeSignUpAuthRepository();
    await pumpApp(tester, repository);
    await signUp(tester);

    await enterCode(tester, '12');

    expect(find.text(AppStrings.codeInvalid), findsOneWidget);
    expect(repository.confirmed, isEmpty);
  });

  testWidgets('going back from the code screen returns to the form', (tester) async {
    await pumpApp(tester, FakeSignUpAuthRepository());
    await signUp(tester);

    expect(find.byKey(const Key('register-wrong-email')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('name')), findsOneWidget);
    expect(find.byKey(const Key('code')), findsNothing);
  });

  testWidgets('the code can be sent again, and then the button waits a minute', (tester) async {
    final repository = FakeSignUpAuthRepository();
    await pumpApp(tester, repository);
    await signUp(tester);

    // A code went out a moment ago, so the button is still counting down.
    expect(tester.widget<TextButton>(find.byKey(const Key('resend'))).onPressed, isNull);

    // The clock runs out.
    await tester.pump(const Duration(seconds: 61));

    expect(tester.widget<TextButton>(find.byKey(const Key('resend'))).onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('resend')));
    await tester.pump();
    await tester.pump();

    expect(repository.resentTo, ['test@example.com']);
    expect(find.text(AppStrings.codeResent), findsOneWidget);

    // And now it waits again.
    expect(tester.widget<TextButton>(find.byKey(const Key('resend'))).onPressed, isNull);

    await tester.pump(const Duration(seconds: 61));
  });

  testWidgets('the form still shows the server errors and stays on the form', (tester) async {
    final repository = FakeSignUpAuthRepository(
      registerError: const ApiError(
        message: 'Data yang dikirim tidak valid.',
        code: 'VALIDATION_FAILED',
        statusCode: 422,
        fieldErrors: {
          'username': ['Username ini sudah dipakai.'],
        },
      ),
    );
    await pumpApp(tester, repository);
    await signUp(tester);

    expect(find.text('Username ini sudah dipakai.'), findsOneWidget);
    expect(find.byKey(const Key('code')), findsNothing);
  });
}
