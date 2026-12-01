import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A push notification, as the app needs it. [data] holds what the server sent
/// besides the text: `notification_id`, `kind`, `cafe_id` and so on.
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;
  final Map<String, String> data;

  /// `check_in`, `rank` or `badge`.
  String? get kind => data['kind'];

  /// The id of the notification in the inbox.
  String? get notificationId => data['notification_id'];

  /// The cafe of a check-in notification.
  int? get cafeId => int.tryParse(data['cafe_id'] ?? '');
}

/// What the app needs from the phone's push system. The real one talks to Firebase;
/// tests and phones without Firebase use [DisabledPushService].
abstract class PushService {
  /// Asks the user to allow notifications (the phone shows its own question the first
  /// time) and tells whether they are allowed now.
  Future<bool> requestPermission();

  /// This phone's address for pushes, or null when it has none.
  Future<String?> token();

  /// The phone got a new address, which the server must learn.
  Stream<String> get tokenRefreshes;

  /// A push arrived while the app was open.
  Stream<PushMessage> get foregroundMessages;

  /// The user tapped a push while the app was in the background.
  Stream<PushMessage> get openedMessages;

  /// The push the user tapped to start the app from closed, if any.
  Future<PushMessage?> takeInitialMessage();

  /// Forgets this phone's address, so the account that signed out gets no more pushes.
  Future<void> deleteToken();
}

/// Does nothing. Used when Firebase is not set up, and in tests.
class DisabledPushService implements PushService {
  const DisabledPushService();

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenRefreshes => Stream<String>.fromIterable(const []);

  @override
  Stream<PushMessage> get foregroundMessages => Stream<PushMessage>.fromIterable(const []);

  @override
  Stream<PushMessage> get openedMessages => Stream<PushMessage>.fromIterable(const []);

  @override
  Future<PushMessage?> takeInitialMessage() async => null;

  @override
  Future<void> deleteToken() async {}
}

/// `main.dart` replaces this with the Firebase one once Firebase has started.
final pushServiceProvider = Provider<PushService>((ref) => const DisabledPushService());
