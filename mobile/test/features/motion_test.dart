import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/core/widgets/rise_in.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/auth/presentation/splash_screen.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';

import '../helpers/fakes.dart';

/// Starts the app. Pass [splashGate] to hold the splash screen open.
Future<void> pumpApp(
  WidgetTester tester, {
  required InMemoryOnboardingStorage onboarding,
  Future<void>? splashGate,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(onboarding),
        splashMinimumProvider.overrideWith((ref) => splashGate ?? Future<void>.value()),
        cafeRepositoryProvider.overrideWithValue(FakeCafeRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );

  if (settle) await tester.pumpAndSettle();
}

void main() {
  testWidgets('the splash screen is held for its minimum time and pulses', (tester) async {
    final gate = Completer<void>();
    await pumpApp(
      tester,
      onboarding: InMemoryOnboardingStorage(seen: true),
      splashGate: gate.future,
      settle: false,
    );
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);

    final logo = find.descendant(
      of: find.byType(SplashScreen),
      matching: find.byType(ScaleTransition),
    );
    final before = tester.widget<ScaleTransition>(logo.first).scale.value;
    await tester.pump(const Duration(milliseconds: 400));
    final after = tester.widget<ScaleTransition>(logo.first).scale.value;
    expect(after, greaterThan(before));

    // Even though the session check is done, the splash stays up.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SplashScreen), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byKey(const Key('email')), findsOneWidget);
  });

  testWidgets('RiseIn fades and slides its child in', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RiseIn(child: Text('hello'))));

    double opacity() => tester
        .widget<Opacity>(find.descendant(of: find.byType(RiseIn), matching: find.byType(Opacity)))
        .opacity;

    expect(opacity(), 0);

    await tester.pump(const Duration(milliseconds: 200));
    expect(opacity(), allOf(greaterThan(0), lessThan(1)));

    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });

  testWidgets('the register screen slides in and back out', (tester) async {
    await pumpApp(tester, onboarding: InMemoryOnboardingStorage(seen: true));

    await tester.tap(find.byKey(const Key('go-register')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Mid-transition both screens are on stage.
    expect(find.byKey(const Key('go-register')), findsOneWidget);
    expect(find.text(AppStrings.registerTitle), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('go-register')), findsNothing);
    expect(find.text(AppStrings.registerTitle), findsOneWidget);

    await tester.tap(find.byKey(const Key('back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Going back: the register screen is still sliding out over the login screen.
    expect(find.byKey(const Key('go-register')), findsOneWidget);
    expect(find.text(AppStrings.registerTitle), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text(AppStrings.registerTitle), findsNothing);
    expect(find.byKey(const Key('go-register')), findsOneWidget);
  });

  testWidgets('a first launch shows the onboarding, then login, and remembers it', (tester) async {
    final onboarding = InMemoryOnboardingStorage();
    await pumpApp(tester, onboarding: onboarding);

    expect(find.text(AppStrings.onb1Title), findsOneWidget);
    expect(find.text(AppStrings.next), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.onb2Title), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.onb3Title), findsOneWidget);
    expect(find.text(AppStrings.start), findsOneWidget);

    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();

    expect(onboarding.seen, isTrue);
    expect(find.byKey(const Key('email')), findsOneWidget);
  });

  testWidgets('skipping the onboarding goes to login and is remembered', (tester) async {
    final onboarding = InMemoryOnboardingStorage();
    await pumpApp(tester, onboarding: onboarding);

    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(onboarding.seen, isTrue);
    expect(find.byKey(const Key('email')), findsOneWidget);
  });
}
