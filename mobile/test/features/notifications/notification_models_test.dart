import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/features/notifications/data/notification_models.dart';

Map<String, dynamic> itemJson({
  String id = '9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11',
  String kind = 'check_in',
  bool read = false,
  Object? params = const {'cafe_id': 12, 'cafe_name': 'Bean Spot', 'points': 10},
}) {
  return {
    'id': id,
    'kind': kind,
    'title': 'Check-in berhasil',
    'body': 'Kamu check-in di Bean Spot dan dapat +10 poin.',
    'params': params,
    'read': read,
    'read_at': read ? '2026-11-29T10:05:00+00:00' : null,
    'created_at': '2026-11-29T10:00:00+00:00',
  };
}

void main() {
  group('InboxItem', () {
    test('reads everything the server sends', () {
      final item = InboxItem.fromJson(itemJson());

      expect(item.id, '9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11');
      expect(item.kind, 'check_in');
      expect(item.title, 'Check-in berhasil');
      expect(item.read, isFalse);
      expect(item.createdAt, DateTime.utc(2026, 11, 29, 10));
      expect(item.cafeId, 12);
    });

    test('a badge notification has its icon', () {
      final item = InboxItem.fromJson(
        itemJson(kind: 'badge', params: {'badge_code': 'reviewer', 'badge_icon': 'x'}),
      );

      expect(item.badgeIcon, 'x');
      expect(item.cafeId, isNull);
    });

    test('empty or odd params are an empty map', () {
      expect(InboxItem.fromJson(itemJson(params: <String, dynamic>{})).params, isEmpty);
      expect(InboxItem.fromJson(itemJson(params: <dynamic>[])).params, isEmpty);
      expect(InboxItem.fromJson(itemJson(params: null)).params, isEmpty);
    });

    test('copyWith changes only the read state', () {
      final item = InboxItem.fromJson(itemJson());
      final read = item.copyWith(read: true);

      expect(read.read, isTrue);
      expect(read.id, item.id);
      expect(read.title, item.title);
      expect(read.params, item.params);
      expect(read.createdAt, item.createdAt);
    });
  });

  group('InboxPage', () {
    test('reads the notifications, the paging and the unread count', () {
      final page = InboxPage.fromJson({
        'data': [itemJson(id: 'a'), itemJson(id: 'b', read: true)],
        'links': {'first': '...', 'last': '...', 'prev': null, 'next': null},
        'meta': {'current_page': 1, 'last_page': 3, 'per_page': 20, 'total': 45},
        'unread_count': 7,
      });

      expect(page.items.map((item) => item.id), ['a', 'b']);
      expect(page.total, 45);
      expect(page.unreadCount, 7);
      expect(page.hasMore, isTrue);
    });

    test('the last page has no more', () {
      final page = InboxPage.fromJson({
        'data': <dynamic>[],
        'meta': {'current_page': 3, 'last_page': 3, 'per_page': 20, 'total': 41},
        'unread_count': 0,
      });

      expect(page.hasMore, isFalse);
    });
  });
}
