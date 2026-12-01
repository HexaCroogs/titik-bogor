import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/notifications/data/notification_models.dart';

void main() {
  test('an announcement from the admins is a normal inbox item', () {
    final item = InboxItem.fromJson({
      'id': '9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11',
      'kind': 'announcement',
      'title': 'Promo kopi',
      'body': 'Diskon hari ini',
      'params': {'announcement_id': 3},
      'read': false,
      'read_at': null,
      'created_at': '2026-12-03T03:00:00+00:00',
    });

    expect(item.kind, 'announcement');
    expect(item.title, 'Promo kopi');
    expect(item.read, isFalse);
    // It opens no screen, so it has no cafe.
    expect(item.cafeId, isNull);
  });
}
