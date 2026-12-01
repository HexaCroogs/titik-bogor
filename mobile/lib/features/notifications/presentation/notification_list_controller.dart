import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/notification_models.dart';
import '../data/notification_repository.dart';

/// How many notifications are unread, for the bell. It is 0 when nobody is signed in.
/// Invalidate it after anything that creates or reads notifications.
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((ref) async {
  final userId = ref.watch(authControllerProvider.select((state) => state.value?.id));

  if (userId == null) return 0;

  return ref.watch(notificationRepositoryProvider).unreadCount();
});

class NotificationListState {
  const NotificationListState({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.unread,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  const NotificationListState.empty()
      : items = const [],
        page = 1,
        hasMore = false,
        unread = 0,
        loadingMore = false,
        loadMoreFailed = false;

  factory NotificationListState.fromPage(InboxPage page) {
    return NotificationListState(
      items: page.items,
      page: page.currentPage,
      hasMore: page.hasMore,
      unread: page.unreadCount,
    );
  }

  final List<InboxItem> items;
  final int page;
  final bool hasMore;

  /// Unread in the whole inbox, not only in the pages loaded so far.
  final int unread;
  final bool loadingMore;
  final bool loadMoreFailed;

  NotificationListState copyWith({
    List<InboxItem>? items,
    int? unread,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) {
    return NotificationListState(
      items: items ?? this.items,
      page: page,
      hasMore: hasMore,
      unread: unread ?? this.unread,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }
}

/// The inbox: the newest page first, more on demand. Reading a notification
/// shows as read at once, and the server is told in the background.
class NotificationListController extends AsyncNotifier<NotificationListState> {
  bool _disposed = false;

  @override
  Future<NotificationListState> build() async {
    _disposed = false;
    ref.onDispose(() => _disposed = true);

    // Another user has another inbox.
    final userId = ref.watch(authControllerProvider.select((state) => state.value?.id));

    if (userId == null) return const NotificationListState.empty();

    final page = await ref.read(notificationRepositoryProvider).list();

    return NotificationListState.fromPage(page);
  }

  Future<void> loadMore() async {
    final current = state.value;

    if (current == null || state.isLoading || !current.hasMore || current.loadingMore) return;

    final loading = current.copyWith(loadingMore: true, loadMoreFailed: false);
    state = AsyncData(loading);

    try {
      final page = await ref.read(notificationRepositoryProvider).list(page: current.page + 1);

      // The inbox was reloaded or closed while this page was loading.
      if (_disposed || !identical(state.value, loading)) return;

      state = AsyncData(
        NotificationListState(
          items: [...current.items, ...page.items],
          page: page.currentPage,
          hasMore: page.hasMore,
          unread: page.unreadCount,
        ),
      );
    } on ApiError {
      if (_disposed || !identical(state.value, loading)) return;

      state = AsyncData(current.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> markRead(String id) async {
    final current = state.value;

    if (current == null) return;

    final matches = current.items.where((item) => item.id == id);

    if (matches.isEmpty || matches.first.read) return;

    state = AsyncData(
      current.copyWith(
        items: [
          for (final item in current.items) item.id == id ? item.copyWith(read: true) : item,
        ],
        unread: current.unread > 0 ? current.unread - 1 : 0,
      ),
    );

    try {
      await ref.read(notificationRepositoryProvider).markRead(id);
    } on ApiError {
      // Show what the server says instead.
      if (!_disposed) ref.invalidateSelf();
    }

    if (!_disposed) ref.invalidate(unreadNotificationsProvider);
  }

  Future<void> markAllRead() async {
    final current = state.value;

    if (current == null || current.unread == 0) return;

    state = AsyncData(
      current.copyWith(
        items: [for (final item in current.items) item.read ? item : item.copyWith(read: true)],
        unread: 0,
      ),
    );

    try {
      await ref.read(notificationRepositoryProvider).markAllRead();
    } on ApiError {
      if (!_disposed) ref.invalidateSelf();
    }

    if (!_disposed) ref.invalidate(unreadNotificationsProvider);
  }
}

final notificationListControllerProvider =
    AsyncNotifierProvider<NotificationListController, NotificationListState>(
  NotificationListController.new,
);
