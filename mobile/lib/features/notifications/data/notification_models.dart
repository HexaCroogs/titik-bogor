/// One notification in the inbox.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.read,
    this.params = const {},
    this.createdAt,
  });

  factory InboxItem.fromJson(Map<String, dynamic> json) {
    final params = json['params'];
    final createdAt = json['created_at'] as String?;

    return InboxItem(
      id: json['id'] as String,
      kind: json['kind'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      read: json['read'] as bool,
      params: params is Map<String, dynamic> ? params : const {},
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
    );
  }

  final String id;

  /// `check_in`, `rank`, `badge` or `announcement`.
  final String kind;
  final String title;
  final String body;
  final bool read;

  /// What the app needs to open the right screen, such as `cafe_id` or `badge_icon`.
  final Map<String, dynamic> params;

  final DateTime? createdAt;

  /// The cafe of a check-in notification.
  int? get cafeId => params['cafe_id'] as int?;

  /// The icon of a badge notification.
  String? get badgeIcon => params['badge_icon'] as String?;

  InboxItem copyWith({bool? read}) {
    return InboxItem(
      id: id,
      kind: kind,
      title: title,
      body: body,
      read: read ?? this.read,
      params: params,
      createdAt: createdAt,
    );
  }
}

class InboxPage {
  const InboxPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.unreadCount,
  });

  factory InboxPage.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;

    return InboxPage(
      items: (json['data'] as List<dynamic>)
          .map((item) => InboxItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
      unreadCount: json['unread_count'] as int,
    );
  }

  final List<InboxItem> items;
  final int currentPage;
  final int lastPage;
  final int total;

  /// Unread in the whole inbox, not only on this page.
  final int unreadCount;

  bool get hasMore => currentPage < lastPage;
}
