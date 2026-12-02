import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/app_user.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/auth/data/email_code_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';

import '../../helpers/email_fakes.dart';
import '../../helpers/fakes.dart';

/// Starts the app. By default signed out (so the login screen shows); with [signedIn] the
/// session is restored from a stored token, as when the app is opened again.
Future<FakeEmailCodeRepository> pumpApp(
  WidgetTester tester, {
  AppUser user = unverifiedUser,
  FakeEmailCodeRepository? codes,
  bool signedIn = false,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final fake = codes ?? FakeEmailCodeRepository();

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(
          InMemoryTokenStorage(signedIn ? 'stored-token' : null),
        ),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(user: user)),
        emailCodeRepositoryProvider.overrideWithValue(fake),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(FakeCafeRepository()),
        checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
        gamificationRepositoryProvider.overrideWithValue(FakeGamificationRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  return fake;
}

Future<void> signIn(WidgetTester tester) async {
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

bool resendIsOff(WidgetTester tester) {
  return tester.widget<TextButton>(find.byKey(const Key('resend'))).onPressed == null;
}

void main() {
  group('verifying the email', () {
    testWidgets('an unverified user is taken to the code screen after signing in', (tester) async {
      await pumpApp(tester);
      await signIn(tester);

      expect(find.byKey(const Key('code')), findsOneWidget);
      expect(find.text(AppStrings.verifyBody('test@example.com')), findsOneWidget);
      expect(find.byKey(const Key('verify-logout')), findsOneWidget);
    });

    testWidgets('a verified user goes straight to the app', (tester) async {
      await pumpApp(tester, user: verifiedUser);
      await signIn(tester);

      expect(find.byKey(const Key('code')), findsNothing);
      expect(find.byKey(const Key('go-profile')), findsOneWidget);
    });

    testWidgets('an unverified admin is not asked', (tester) async {
      const admin = AppUser(
        id: 9,
        name: 'Admin',
        username: 'admin',
        email: 'admin@example.com',
        role: 'admin',
        totalPoints: 0,
        totalCheckins: 0,
        emailVerified: false,
      );

      await pumpApp(tester, user: admin);
      await signIn(tester);

      expect(find.byKey(const Key('code')), findsNothing);
      expect(find.byKey(const Key('go-profile')), findsOneWidget);
    });

    testWidgets('a code that is not six digits is refused before asking the server', (tester) async {
      final codes = await pumpApp(tester);
      await signIn(tester);

      await enterCode(tester, '12');

      expect(find.text(AppStrings.codeInvalid), findsOneWidget);
      expect(codes.verifiedCodes, isEmpty);
    });

    testWidgets('a wrong code shows the server message and stays on the screen', (tester) async {
      final codes = await pumpApp(tester, codes: FakeEmailCodeRepository(verifyError: invalidCode()));
      await signIn(tester);

      await enterCode(tester, '123456');

      expect(codes.verifiedCodes, ['123456']);
      expect(find.text('Kode salah atau sudah kedaluwarsa.'), findsOneWidget);
      expect(find.byKey(const Key('code')), findsOneWidget);
    });

    testWidgets('the right code verifies the email and opens the app', (tester) async {
      final codes = await pumpApp(tester);
      await signIn(tester);

      // People paste the code with a space in the middle.
      await enterCode(tester, '123 456');

      expect(codes.verifiedCodes, ['123456']);
      expect(find.byKey(const Key('code')), findsNothing);
      expect(find.byKey(const Key('go-profile')), findsOneWidget);
      expect(find.text(AppStrings.verifyDone), findsOneWidget);
    });

    testWidgets('there is no way past the code screen except verifying or signing out', (tester) async {
      await pumpApp(tester);
      await signIn(tester);

      // Skipping is not offered.
      expect(find.text('Nanti saja'), findsNothing);
      expect(find.byKey(const Key('go-profile')), findsNothing);
    });

    testWidgets('an unverified user who reopens the app is asked again', (tester) async {
      await pumpApp(tester, signedIn: true);

      expect(find.byKey(const Key('code')), findsOneWidget);
      expect(find.byKey(const Key('go-profile')), findsNothing);
    });

    testWidgets('signing out from the code screen returns to login', (tester) async {
      await pumpApp(tester);
      await signIn(tester);

      expect(find.byKey(const Key('verify-wrong-email')), findsOneWidget);

      await tester.tap(find.byKey(const Key('verify-logout')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('go-register')), findsOneWidget);
      expect(find.byKey(const Key('code')), findsNothing);
    });

    testWidgets('sending the code again waits a minute before it can be used again', (tester) async {
      final codes = await pumpApp(tester);
      await signIn(tester);

      expect(resendIsOff(tester), isFalse);

      await tester.tap(find.byKey(const Key('resend')));
      await tester.pump();
      await tester.pump();

      expect(codes.resendCalls, 1);
      expect(find.text(AppStrings.codeResent), findsOneWidget);
      expect(resendIsOff(tester), isTrue);

      // The clock runs out.
      await tester.pump(const Duration(seconds: 61));

      expect(resendIsOff(tester), isFalse);
    });

    testWidgets('when the server says wait, the button waits too', (tester) async {
      await pumpApp(tester, codes: FakeEmailCodeRepository(resendError: cooldown()));
      await signIn(tester);

      await tester.tap(find.byKey(const Key('resend')));
      await tester.pump();
      await tester.pump();

      expect(find.text('Tunggu sebentar sebelum meminta kode baru.'), findsOneWidget);
      expect(resendIsOff(tester), isTrue);

      await tester.pump(const Duration(seconds: 61));
    });
  });

  group('forgot password', () {
    testWidgets('asks for a code, then sets a new password and returns to login', (tester) async {
      final codes = await pumpApp(tester);

      await tester.tap(find.byKey(const Key('go-forgot')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.forgotBody), findsOneWidget);

      await tester.enterText(find.byKey(const Key('email')), 'test@example.com');
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(codes.forgotEmails, ['test@example.com']);

      // The next screen already knows the address.
      expect(find.text(AppStrings.resetBody), findsOneWidget);
      expect(find.text('test@example.com'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('code')), '654321');
      await tester.enterText(find.byKey(const Key('password')), 'new-secret-123');
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(codes.resets.single.email, 'test@example.com');
      expect(codes.resets.single.code, '654321');
      expect(codes.resets.single.password, 'new-secret-123');

      // Back on the login screen, with a message.
      expect(find.byKey(const Key('go-register')), findsOneWidget);
      expect(find.text(AppStrings.passwordReset), findsOneWidget);
    });

    testWidgets('a wrong code is explained and nothing changes', (tester) async {
      await pumpApp(tester, codes: FakeEmailCodeRepository(resetError: invalidCode()));

      await tester.tap(find.byKey(const Key('go-forgot')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), 'test@example.com');
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('code')), '000000');
      await tester.enterText(find.byKey(const Key('password')), 'new-secret-123');
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('reset-error')), findsOneWidget);
      expect(find.text('Kode salah atau sudah kedaluwarsa.'), findsOneWidget);
      expect(find.byKey(const Key('go-register')), findsNothing);
    });

    testWidgets('the email is required', (tester) async {
      final codes = await pumpApp(tester);

      await tester.tap(find.byKey(const Key('go-forgot')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.fieldRequired), findsOneWidget);
      expect(codes.forgotEmails, isEmpty);
    });
  });
}
