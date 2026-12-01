import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/features/notifications/data/notification_models.dart';
import 'package:titik_bogor/features/notifications/data/notification_repository.dart';

/// A notification of the given kind (`check_in`, `rank` or `badge`), with the
/// params the server sends for that kind. Made five minutes ago.
InboxItem makeInboxItem(
  String id, {
  String kind = 'check_in',
  String? title,
  String? body,
  bool read = false,
  Map<String, dynamic>? params,
  DateTime? createdAt,
}) {
  return InboxItem(
    id: id,
    kind: kind,
    title: title ?? 'Judul $id',
    body: body ?? 'Isi $id',
    read: read,
    params: params ??
        switch (kind) {
          'check_in' => {'cafe_id': 1, 'cafe_name': 'Kopi Satu', 'points': 10},
          'badge' => {'badge_code': 'reviewer', 'badge_icon': '\u{270D}\u{FE0F}'},
          _ => {'rank': 8, 'milestone': 10},
        },
    createdAt: createdAt ?? DateTime.now().subtract(const Duration(minutes: 5)),
  );
}

class FakeNotificationRepository extends Fake implements NotificationRepository {
  FakeNotificationRepository({this.pages = const [], this.failFirstList = false});

  /// Page n of the inbox is `pages[n - 1]`. No pages means an empty inbox.
  final List<List<InboxItem>> pages;
  bool failFirstList;

  /// What the app told the server, so tests can check it.
  final List<String> markedRead = [];
  int markAllCalls = 0;
  int listCalls = 0;
  int countCalls = 0;

  final Set<String> _readIds = {};
  final List<InboxItem> _received = [];
  bool _allRead = false;

  /// Simulates the server adding a notification, for example after a check-in.
  /// It shows on the first page, newest first.
  void receive(InboxItem item) => _received.insert(0, item);

  List<InboxItem> get _all => [..._received, for (final page in pages) ...page];

  bool _isRead(InboxItem item) => _allRead || item.read || _readIds.contains(item.id);

  /// What the server would count as unread right now.
  int get unread => _all.where((item) => !_isRead(item)).length;

  @override
  Future<InboxPage> list({int page = 1, int perPage = 20}) async {
    listCalls++;

    if (failFirstList) {
      failFirstList = false;
      throw const ApiError(message: 'Server error.', code: 'SERVER_ERROR', statusCode: 500);
    }

    if (pages.isEmpty && _received.isEmpty) {
      return const InboxPage(items: [], currentPage: 1, lastPage: 1, total: 0, unreadCount: 0);
    }

    final onPage = [
      if (page == 1) ..._received,
      if (pages.isNotEmpty) ...pages[page - 1],
    ];

    return InboxPage(
      items: [for (final item in onPage) _isRead(item) ? item.copyWith(read: true) : item],
      currentPage: page,
      lastPage: pages.isEmpty ? 1 : pages.length,
      total: _all.length,
      unreadCount: unread,
    );
  }

  @override
  Future<int> unreadCount() async {
    countCalls++;

    return unread;
  }

  @override
  Future<void> markRead(String id) async {
    markedRead.add(id);
    _readIds.add(id);
  }

  @override
  Future<void> markAllRead() async {
    markAllCalls++;
    _allRead = true;
  }
}
