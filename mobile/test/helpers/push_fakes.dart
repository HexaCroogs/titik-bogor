import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/push/push_service.dart';
import 'package:titik_bogor/features/push/data/device_repository.dart';

/// A phone's push system that tests can steer: pushes arrive when a test says so.
class FakePushService implements PushService {
  FakePushService({this.allowed = true, this.currentToken = 'token-1', this.initial});

  /// What the user answers when the phone asks to allow notifications.
  bool allowed;
  String? currentToken;

  /// The push that started the app, if any.
  PushMessage? initial;

  int permissionRequests = 0;
  int tokenDeletions = 0;

  final _refreshes = StreamController<String>.broadcast();
  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();

  /// The phone gets a new address.
  void refreshToken(String token) {
    currentToken = token;
    _refreshes.add(token);
  }

  /// A push arrives while the app is open.
  void receive(PushMessage message) => _foreground.add(message);

  /// The user taps a push while the app is in the background.
  void tap(PushMessage message) => _opened.add(message);

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;

    return allowed;
  }

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenRefreshes => _refreshes.stream;

  @override
  Stream<PushMessage> get foregroundMessages => _foreground.stream;

  @override
  Stream<PushMessage> get openedMessages => _opened.stream;

  @override
  Future<PushMessage?> takeInitialMessage() async {
    final message = initial;
    initial = null;

    return message;
  }

  @override
  Future<void> deleteToken() async {
    tokenDeletions++;
  }
}

class FakeDeviceRepository extends Fake implements DeviceRepository {
  FakeDeviceRepository({this.registerError, this.unregisterError});

  ApiError? registerError;
  ApiError? unregisterError;

  /// What the app told the server, in order.
  final List<String> registered = [];
  final List<String> removed = [];

  @override
  Future<void> register(String token) async {
    if (registerError != null) throw registerError!;
    registered.add(token);
  }

  @override
  Future<void> unregister(String token) async {
    if (unregisterError != null) throw unregisterError!;
    removed.add(token);
  }
}

const serverDown = ApiError(message: 'Server error.', code: 'SERVER_ERROR', statusCode: 500);

/// A push the server sends for a check-in at the given cafe.
PushMessage checkInPush({int cafeId = 1, String? notificationId = 'n1'}) {
  return PushMessage(
    title: 'Check-in berhasil',
    body: 'Kamu check-in di Kopi Satu.',
    data: {
      'kind': 'check_in',
      'cafe_id': '$cafeId',
      'notification_id': ?notificationId,
    },
  );
}

PushMessage pushOf(String kind, {String? notificationId = 'n1'}) {
  return PushMessage(
    title: 'Judul',
    body: 'Isi',
    data: {
      'kind': kind,
      'notification_id': ?notificationId,
    },
  );
}
