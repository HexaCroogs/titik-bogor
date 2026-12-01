// firebase_messaging 17 deprecates the FCM token calls in favour of Firebase Installation IDs
// (register() and onRegistered). The deprecated calls still work, and our server sends to FCM
// tokens, so we keep them until the server side is ready for installation IDs.
// ignore_for_file: deprecated_member_use

import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_service.dart';

/// Push through Firebase Cloud Messaging.
class FirebasePushService implements PushService {
  FirebasePushService([FirebaseMessaging? messaging])
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get foregroundMessages => FirebaseMessaging.onMessage.map(_convert);

  @override
  Stream<PushMessage> get openedMessages => FirebaseMessaging.onMessageOpenedApp.map(_convert);

  @override
  Future<PushMessage?> takeInitialMessage() async {
    final message = await _messaging.getInitialMessage();

    return message == null ? null : _convert(message);
  }

  @override
  Future<void> deleteToken() => _messaging.deleteToken();

  static PushMessage _convert(RemoteMessage message) {
    return PushMessage(
      title: message.notification?.title,
      body: message.notification?.body,
      data: {for (final entry in message.data.entries) entry.key: '${entry.value}'},
    );
  }
}
