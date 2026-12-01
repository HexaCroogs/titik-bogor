import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/app.dart';
import 'package:titik_bogor/core/l10n/app_strings.dart';
import 'package:titik_bogor/core/router/splash_minimum.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/cafes/data/cafe_models.dart';
import 'package:titik_bogor/features/cafes/data/cafe_repository.dart';
import 'package:titik_bogor/features/checkins/data/check_in_repository.dart';
import 'package:titik_bogor/features/gamification/data/gamification_repository.dart';
import 'package:titik_bogor/features/location/data/location_service.dart';
import 'package:titik_bogor/features/notifications/data/notification_repository.dart';
import 'package:titik_bogor/features/onboarding/data/onboarding_storage.dart';
import 'package:titik_bogor/features/reviews/data/review_repository.dart';

import '../../helpers/fakes.dart';
import '../../helpers/notification_fakes.dart';
import '../../helpers/review_fakes.dart';

/// Starts the app on the explore tab, signed in. The one cafe is "Kopi Satu".
Future<FakeNotificationRepository> openApp(
  WidgetTester tester, {
  FakeNotificationRepository? notifications,
  CafeDetail? detail,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final inbox = notifications ?? FakeNotificationRepository();

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        tokenStorageProvider.overrideWithValue(InMemoryTokenStorage('stored-token')),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        onboardingStorageProvider.overrideWithValue(InMemoryOnboardingStorage(seen: true)),
        splashMinimumProvider.overrideWith((ref) async {}),
        cafeRepositoryProvider.overrideWithValue(
          FakeCafeRepository(
            pages: [onePage([makeCafe(1, name: 'Kopi Satu')])],
            details: {1: ?detail},
          ),
        ),
        notificationRepositoryProvider.overrideWithValue(inbox),
        reviewRepositoryProvider.overrideWithValue(FakeReviewRepository()),
        checkInRepositoryProvider.overrideWithValue(FakeCheckInRepository()),
        gamificationRepositoryProvider.overrideWithValue(FakeGamificationRepository()),
        locationServiceProvider.overrideWithValue(
          FakeLocationService(
            currentStatus: LocationStatus.denied,
            requestResult: LocationStatus.granted,
          ),
        ),
      ],
      child: const TitikBogorApp(),
    ),
  );
  await tester.pumpAndSettle();

  return inbox;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> openInbox(WidgetTester tester) => tapKey(tester, 'open-notifications');

Finder countBadge() => find.byKey(const Key('notification-count'));

void main() {
  group('the bell', () {
    testWidgets('shows how many notifications are unread', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1'), makeInboxItem('n2'), makeInboxItem('n3', read: true)],
          ],
        ),
      );

      expect(countBadge(), findsOneWidget);
      expect(find.descendant(of: countBadge(), matching: find.text('2')), findsOneWidget);
    });

    testWidgets('shows 9+ for ten or more', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [for (var i = 1; i <= 12; i++) makeInboxItem('n$i')],
          ],
        ),
      );

      expect(find.descendant(of: countBadge(), matching: find.text('9+')), findsOneWidget);
    });

    testWidgets('has no count when everything is read', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1', read: true)],
          ],
        ),
      );

      expect(find.byKey(const Key('open-notifications')), findsOneWidget);
      expect(countBadge(), findsNothing);
    });

    testWidgets('is also on the other main tabs', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
      );

      await tester.tap(find.byKey(const Key('nav-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('leaderboard-list')), findsOneWidget);
      expect(countBadge(), findsOneWidget);
    });

    testWidgets('after a check-in the bell shows the new count', (tester) async {
      final inbox = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
        detail: CafeDetail(
          id: 1,
          name: 'Kopi Detail',
          category: const CafeCategory(id: 1, name: 'Kafe', slug: 'kafe'),
          latitude: -6.5953,
          longitude: 106.7948,
          ratingAvg: 0,
          ratingCount: 0,
          checkIn: const CheckInRules(radiusM: 100, points: 10, checkedInToday: false),
        ),
      );
      expect(find.descendant(of: countBadge(), matching: find.text('1')), findsOneWidget);

      await tester.tap(find.text('Kopi Satu'));
      await tester.pumpAndSettle();

      // The server adds a notification for the check-in.
      inbox.receive(makeInboxItem('n2', kind: 'badge'));
      await tapKey(tester, 'check-in');

      // The explore tab is covered while the check-in is on screen, so its bell waits.
      // The Badge tab has a bell of its own, and it asks at once.
      await tapKey(tester, 'check-in-badges');

      expect(find.byKey(const Key('badges-list')), findsOneWidget);
      expect(find.descendant(of: countBadge(), matching: find.text('2')), findsOneWidget);
    });
  });

  group('the inbox', () {
    testWidgets('opens from the bell and goes back', (tester) async {
      await openApp(tester);

      await openInbox(tester);
      expect(find.text(AppStrings.notificationsTitle), findsOneWidget);

      await tapKey(tester, 'back');
      expect(find.byKey(const Key('open-notifications')), findsOneWidget);
    });

    testWidgets('lists each notification with its text and an unread dot', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [
              makeInboxItem('n1', title: 'Check-in berhasil', body: 'Kamu check-in di Kopi Satu.'),
              makeInboxItem('n2', kind: 'rank', title: 'Masuk 10 besar!', body: 'Naik ke #8.', read: true),
            ],
          ],
        ),
      );

      await openInbox(tester);

      expect(find.text('Check-in berhasil'), findsOneWidget);
      expect(find.text('Kamu check-in di Kopi Satu.'), findsOneWidget);
      expect(find.text('Masuk 10 besar!'), findsOneWidget);
      expect(find.text('5 mnt lalu'), findsNWidgets(2));
      expect(find.byKey(const Key('unread-dot-n1')), findsOneWidget);
      expect(find.byKey(const Key('unread-dot-n2')), findsNothing);
      expect(find.text(AppStrings.unreadCount(1)), findsOneWidget);
    });

    testWidgets('each kind has its own icon', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [
              makeInboxItem('n1'),
              makeInboxItem('n2', kind: 'rank'),
              makeInboxItem('n3', kind: 'badge'),
            ],
          ],
        ),
      );

      await openInbox(tester);

      expect(find.text('\u2615'), findsOneWidget);
      expect(find.text('\u{1F4C8}'), findsOneWidget);
      expect(find.text('\u{270D}\u{FE0F}'), findsOneWidget);
    });

    testWidgets('an empty inbox says what will show up', (tester) async {
      await openApp(tester);

      await openInbox(tester);

      expect(find.byKey(const Key('notifications-empty')), findsOneWidget);
      expect(find.text(AppStrings.notificationsEmptyTitle), findsOneWidget);
      expect(find.text(AppStrings.notificationsEmptyBody), findsOneWidget);
      expect(find.byKey(const Key('mark-all-read')), findsNothing);
    });

    testWidgets('a failed load can be tried again', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
          failFirstList: true,
        ),
      );

      await openInbox(tester);
      expect(find.text(AppStrings.notificationsLoadError), findsOneWidget);

      await tapKey(tester, 'notifications-retry');

      expect(find.text('Judul n1'), findsOneWidget);
      expect(find.text(AppStrings.notificationsLoadError), findsNothing);
    });

    testWidgets('older notifications can be loaded', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
            [makeInboxItem('n2')],
          ],
        ),
      );

      await openInbox(tester);
      expect(find.text('Judul n2'), findsNothing);

      await tapKey(tester, 'notifications-more');

      expect(find.text('Judul n1'), findsOneWidget);
      expect(find.text('Judul n2'), findsOneWidget);
      expect(find.byKey(const Key('notifications-more')), findsNothing);
    });
  });

  group('reading notifications', () {
    testWidgets('a check-in opens the cafe and is marked read', (tester) async {
      final inbox = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1')],
          ],
        ),
      );

      await openInbox(tester);
      await tapKey(tester, 'notification-n1');

      expect(inbox.markedRead, ['n1']);
      expect(find.text('Detail 1'), findsOneWidget);
    });

    testWidgets('a rank opens the Peringkat tab', (tester) async {
      final inbox = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1', kind: 'rank')],
          ],
        ),
      );

      await openInbox(tester);
      await tapKey(tester, 'notification-n1');

      expect(inbox.markedRead, ['n1']);
      expect(find.byKey(const Key('leaderboard-list')), findsOneWidget);
    });

    testWidgets('a badge opens the Badge tab', (tester) async {
      final inbox = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1', kind: 'badge')],
          ],
        ),
      );

      await openInbox(tester);
      await tapKey(tester, 'notification-n1');

      expect(inbox.markedRead, ['n1']);
      expect(find.byKey(const Key('badges-list')), findsOneWidget);
    });

    testWidgets('the count on the bell goes down after reading one', (tester) async {
      await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1', kind: 'rank'), makeInboxItem('n2', kind: 'rank')],
          ],
        ),
      );
      expect(find.descendant(of: countBadge(), matching: find.text('2')), findsOneWidget);

      // A rank notification opens the Peringkat tab, where the bell shows the new count.
      await openInbox(tester);
      await tapKey(tester, 'notification-n1');

      expect(find.byKey(const Key('leaderboard-list')), findsOneWidget);
      expect(find.descendant(of: countBadge(), matching: find.text('1')), findsOneWidget);
    });

    testWidgets('"Tandai semua dibaca" reads everything and clears the count', (tester) async {
      final inbox = await openApp(
        tester,
        notifications: FakeNotificationRepository(
          pages: [
            [makeInboxItem('n1'), makeInboxItem('n2')],
          ],
        ),
      );

      await openInbox(tester);
      await tapKey(tester, 'mark-all-read');

      expect(inbox.markAllCalls, 1);
      expect(find.byKey(const Key('unread-dot-n1')), findsNothing);
      expect(find.byKey(const Key('unread-dot-n2')), findsNothing);
      expect(find.text(AppStrings.allRead), findsOneWidget);

      final button = tester.widget<TextButton>(find.byKey(const Key('mark-all-read')));
      expect(button.onPressed, isNull);

      await tapKey(tester, 'back');
      expect(countBadge(), findsNothing);
    });
  });
}
