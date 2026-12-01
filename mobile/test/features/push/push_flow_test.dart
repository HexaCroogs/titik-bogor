import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/push/push_service.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/notifications/data/notification_repository.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/push/data/device_repository.dart';
import 'package:titik_bogor/features/reviews/data/review_repository.dart';

import '../../helpers/fakes.dart';
import '../../helpers/notification_fakes.dart';
import '../../helpers/push_fakes.dart';
import '../../helpers/review_fakes.dart';

/// What a test can look at after the app has started.
class Started {
  const Started({required this.push, required this.devices, required this.inbox});

  final FakePushService push;
  final FakeDeviceRepository devices;
  final FakeNotificationRepository inbox;
}

/// Starts the app on the explore tab, signed in. The one cafe is "Kopi Satu".
Future<Started> openApp(
  WidgetTester tester, {
  FakePushService? push,
  FakeDeviceRepository? devices,
  FakeNotificationRepository? notifications,
  FakeAuthRepository? auth,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final started = Started(
    push: push ?? FakePushService(),
    devices: devices ?? FakeDeviceRepository(),
    inbox: notifications ?? FakeNotificationRepository(),
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(
          FakeCafeRepository(pages: [onePage([makeCafe(1, name: 'Kopi Satu')])]),
        ),
        notificationRepositoryProvider.overrideWithValue(started.inbox),
        reviewRepositoryProvider.overrideWithValue(FakeReviewRepository()),
        checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
        gamificationRepositoryProvider.overrideWithValue(FakeGamificationRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(currentStatus: LocationStatus.denied),
        ),
        pushServiceProvider.overrideWithValue(started.push),
        deviceRepositoryProvider.overrideWithValue(started.devices),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  return started;
}

Finder countBadge() => find.byKey(const Key('notification-count'));

Future<void> logOut(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-3')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('segment-1')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('profile-logout')));
  await tester.pumpAndSettle();
}

void main() {
  group('registering the phone', () {
    testWidgets('asks to allow notifications and registers the phone after sign-in', (tester) async {
      final app = await openApp(tester);

      expect(app.push.permissionRequests, 1);
      expect(app.devices.registered, ['token-1']);
    });

    testWidgets('does not register the phone when notifications are not allowed', (tester) async {
      final app = await openApp(tester, push: FakePushService(allowed: false));

      expect(app.push.permissionRequests, 1);
      expect(app.devices.registered, isEmpty);
    });

    testWidgets('does nothing when the phone has no address yet', (tester) async {
      final app = await openApp(tester, push: FakePushService(currentToken: null));

      expect(app.devices.registered, isEmpty);
    });

    testWidgets('registers the new address when the phone gets one', (tester) async {
      final app = await openApp(tester);

      app.push.refreshToken('token-2');
      await tester.pumpAndSettle();

      expect(app.devices.registered, ['token-1', 'token-2']);
    });

    testWidgets('a server that is down does not break the app', (tester) async {
      final app = await openApp(
        tester,
        devices: FakeDeviceRepository(registerError: serverDown),
      );

      expect(app.devices.registered, isEmpty);
      expect(find.text('Kopi Satu'), findsOneWidget);
    });
  });

  group('signing out', () {
    testWidgets('takes the phone off the account and forgets its address', (tester) async {
      final app = await openApp(tester);

      await logOut(tester);

      expect(app.devices.removed, ['token-1']);
      expect(app.push.tokenDeletions, 1);
      expect(find.byKey(const Key('email')), findsOneWidget);
    });

    testWidgets('still signs out when the server cannot be reached', (tester) async {
      final app = await openApp(
        tester,
        devices: FakeDeviceRepository(unregisterError: serverDown),
      );

      await logOut(tester);

      expect(app.devices.removed, isEmpty);
      expect(app.push.tokenDeletions, 1);
      expect(find.byKey(const Key('email')), findsOneWidget);
    });

    testWidgets('a phone without an address signs out without a request', (tester) async {
      final app = await openApp(tester, push: FakePushService(currentToken: null));

      await logOut(tester);

      expect(app.devices.removed, isEmpty);
      expect(find.byKey(const Key('email')), findsOneWidget);
    });
  });

  group('a push while the app is open', () {
    testWidgets('updates the count on the bell', (tester) async {
      final app = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
      );
      expect(find.descendant(of: countBadge(), matching: find.text('1')), findsOneWidget);

      app.inbox.receive(makeInboxItem('n2'));
      app.push.receive(checkInPush(notificationId: 'n2'));
      await tester.pumpAndSettle();

      expect(find.descendant(of: countBadge(), matching: find.text('2')), findsOneWidget);
    });
  });

  group('tapping a push', () {
    testWidgets('a check-in opens the cafe and marks the notification read', (tester) async {
      final app = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
      );

      app.push.tap(checkInPush());
      await tester.pumpAndSettle();

      expect(find.text('Detail 1'), findsOneWidget);
      expect(app.inbox.markedRead, ['n1']);
    });

    testWidgets('a rank opens the Peringkat tab, and the bell count goes down', (tester) async {
      final app = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1', kind: 'rank'), makeInboxItem('n2', kind: 'rank')],
          ],
        ),
      );
      expect(find.descendant(of: countBadge(), matching: find.text('2')), findsOneWidget);

      app.push.tap(pushOf('rank'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('leaderboard-list')), findsOneWidget);
      expect(app.inbox.markedRead, ['n1']);
      expect(find.descendant(of: countBadge(), matching: find.text('1')), findsOneWidget);
    });

    testWidgets('a badge opens the Badge tab', (tester) async {
      final app = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1', kind: 'badge')],
          ],
        ),
      );

      app.push.tap(pushOf('badge'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('badges-list')), findsOneWidget);
      expect(app.inbox.markedRead, ['n1']);
    });

    testWidgets('a push of an unknown kind opens the inbox', (tester) async {
      final app = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
      );

      app.push.tap(pushOf('something_new'));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.notificationsTitle), findsOneWidget);
    });

    testWidgets('a check-in push without a cafe opens the inbox', (tester) async {
      final app = await openApp(tester);

      app.push.tap(pushOf('check_in', notificationId: null));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.notificationsTitle), findsOneWidget);
      expect(app.inbox.markedRead, isEmpty);
    });
  });

  group('starting the app from a push', () {
    testWidgets('a check-in push opens the cafe', (tester) async {
      final app = await openApp(
        tester,
        push: FakePushService(initial: checkInPush()),
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
      );

      expect(find.text('Detail 1'), findsOneWidget);
      expect(app.inbox.markedRead, ['n1']);
    });

    testWidgets('a rank push opens the Peringkat tab', (tester) async {
      await openApp(tester, push: FakePushService(initial: pushOf('rank')));

      expect(find.byKey(const Key('leaderboard-list')), findsOneWidget);
    });

    testWidgets('the phone is still registered', (tester) async {
      final app = await openApp(tester, push: FakePushService(initial: pushOf('rank')));

      expect(app.devices.registered, ['token-1']);
    });
  });
}
