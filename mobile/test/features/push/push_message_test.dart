import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/push/push_service.dart';

void main() {
  test('reads the kind, the notification and the cafe from the data', () {
    const message = PushMessage(
      data: {'kind': 'check_in', 'notification_id': 'abc', 'cafe_id': '12'},
    );

    expect(message.kind, 'check_in');
    expect(message.notificationId, 'abc');
    expect(message.cafeId, 12);
  });

  test('missing or broken data gives nulls', () {
    const empty = PushMessage();
    const broken = PushMessage(data: {'cafe_id': 'abc'});

    expect(empty.kind, isNull);
    expect(empty.notificationId, isNull);
    expect(empty.cafeId, isNull);
    expect(broken.cafeId, isNull);
  });

  test('a phone without Firebase never has an address or pushes', () async {
    const service = DisabledPushService();

    expect(await service.requestPermission(), isFalse);
    expect(await service.token(), isNull);
    expect(await service.takeInitialMessage(), isNull);
    expect(await service.tokenRefreshes.isEmpty, isTrue);
    expect(await service.foregroundMessages.isEmpty, isTrue);
    expect(await service.openedMessages.isEmpty, isTrue);
    await service.deleteToken();
  });
}
