import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/push/push_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/router/splash_minimum.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/presentation/notification_list_controller.dart';
import 'push_registration.dart';

/// Wires pushes to the app while somebody is signed in: registers the phone, keeps
/// the bell up to date, and opens the right screen when a push is tapped.
///
/// Watch it once, near the top of the app. It does nothing while signed out.
final pushCoordinatorProvider = Provider<void>((ref) {
  final userId = ref.watch(authControllerProvider.select((state) => state.value?.id));

  if (userId == null) return;

  final push = ref.watch(pushServiceProvider);
  var active = true;
  final subscriptions = <StreamSubscription<Object?>>[];

  ref.onDispose(() {
    active = false;

    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
  });

  Future<void> register(String token) async {
    try {
      await ref.read(pushRegistrationProvider).register(token);
    } on ApiError {
      // Tried again the next time the app starts.
    }
  }

  void refreshInbox() {
    if (!active) return;

    ref.invalidate(unreadNotificationsProvider);
    ref.invalidate(notificationListControllerProvider);
  }

  Future<void> markRead(String id) async {
    try {
      await ref.read(notificationRepositoryProvider).markRead(id);
    } on ApiError {
      // The inbox shows what the server says.
    }

    refreshInbox();
  }

  void open(PushMessage message) {
    if (!active) return;

    final id = message.notificationId;
    if (id != null) unawaited(markRead(id));

    final router = ref.read(routerProvider);

    switch (message.kind) {
      case 'check_in' when message.cafeId != null:
        router.push('/cafes/${message.cafeId}');
      case 'rank':
        router.go('/leaderboard');
      case 'badge':
        router.go('/badges');
      default:
        router.push('/notifications');
    }
  }

  Future<void> start() async {
    try {
      // A push that started the app from closed: open it once the app has finished
      // starting, or the router would send it back to the splash screen.
      final initial = await push.takeInitialMessage();

      if (initial != null) {
        await ref.read(splashMinimumProvider.future);
        await Future<void>.delayed(Duration.zero);

        open(initial);
      }

      if (!active || !await push.requestPermission() || !active) return;

      final token = await push.token();

      if (token != null && active) await register(token);
    } on Exception {
      // Pushes are a bonus. The app works the same without them.
    }
  }

  subscriptions
    ..add(push.tokenRefreshes.listen(register))
    ..add(push.foregroundMessages.listen((_) => refreshInbox()))
    ..add(push.openedMessages.listen(open));

  unawaited(start());
});
