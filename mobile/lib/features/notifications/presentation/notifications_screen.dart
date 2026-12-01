import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/rise_in.dart';
import '../data/notification_models.dart';
import 'notification_list_controller.dart';

/// The inbox: check-ins, rank groups, badges and announcements, newest first.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();

    // An inbox opened before shows at once while the newest loads. The first time,
    // the screen is already loading it, so nothing more is needed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final current = ref.read(notificationListControllerProvider);

      if (current.hasValue && !current.isLoading) {
        ref.invalidate(notificationListControllerProvider);
        ref.invalidate(unreadNotificationsProvider);
      }
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(notificationListControllerProvider);
    ref.invalidate(unreadNotificationsProvider);

    try {
      await ref.read(notificationListControllerProvider.future);
    } on Exception {
      // The screen shows the error itself.
    }
  }

  /// Marks the notification read and goes to what it is about.
  void _open(InboxItem item) {
    ref.read(notificationListControllerProvider.notifier).markRead(item.id);

    switch (item.kind) {
      case 'check_in':
        final cafeId = item.cafeId;

        if (cafeId != null) context.push('/cafes/$cafeId');
      case 'rank':
        context.go('/leaderboard');
      case 'badge':
        context.go('/badges');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(
        title: AppStrings.notificationsTitle,
        onBack: () => context.canPop() ? context.pop() : context.go('/'),
      ),
      body: ref.watch(notificationListControllerProvider).when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _LoadError(
              onRetry: () => ref.invalidate(notificationListControllerProvider),
            ),
            data: (state) => RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                key: const Key('notifications-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (state.items.isEmpty)
                    const _EmptyInbox()
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        _Summary(
                          unread: state.unread,
                          onMarkAll: () =>
                              ref.read(notificationListControllerProvider.notifier).markAllRead(),
                        ),
                        for (final (index, item) in state.items.indexed)
                          RiseIn(
                            key: ValueKey('rise-notification-${item.id}'),
                            index: index > 10 ? 10 : index,
                            child: _NotificationCard(item: item, onTap: () => _open(item)),
                          ),
                        if (state.loadingMore)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else ...[
                          if (state.loadMoreFailed)
                            Text(
                              AppStrings.notificationsLoadError,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.red),
                            ),
                          if (state.hasMore)
                            AppButton(
                              key: const Key('notifications-more'),
                              label: AppStrings.loadMore,
                              ghost: true,
                              onPressed: () =>
                                  ref.read(notificationListControllerProvider.notifier).loadMore(),
                            ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
    );
  }
}

/// "3 belum dibaca" and the button to read them all.
class _Summary extends StatelessWidget {
  const _Summary({required this.unread, required this.onMarkAll});

  final int unread;
  final VoidCallback onMarkAll;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            unread == 0 ? AppStrings.allRead : AppStrings.unreadCount(unread),
            key: const Key('notifications-summary'),
            style: textTheme.bodySmall,
          ),
        ),
        TextButton(
          key: const Key('mark-all-read'),
          onPressed: unread == 0 ? null : onMarkAll,
          child: const Text(AppStrings.markAllRead),
        ),
      ],
    );
  }
}

String _icon(InboxItem item) {
  return switch (item.kind) {
    'check_in' => '\u2615',
    'rank' => '\u{1F4C8}',
    'announcement' => '\u{1F4E2}',
    _ => item.badgeIcon ?? '\u{1F396}\u{FE0F}',
  };
}

/// One notification. Unread ones are tinted and have a dot, like the user's own
/// row on the leaderboard.
class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final InboxItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final unread = !item.read;
    final created = item.createdAt;

    return Card(
      key: Key('notification-${item.id}'),
      clipBehavior: Clip.antiAlias,
      color: unread ? AppColors.rust.withValues(alpha: 0.08) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: unread ? AppColors.rust : AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0x33D89A3F),
                  shape: BoxShape.circle,
                ),
                child: Text(_icon(item), style: const TextStyle(fontSize: 20)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      item.title,
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    Text(
                      item.body,
                      style: textTheme.bodyMedium?.copyWith(
                        color: unread ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                    if (created != null) Text(relativeTime(created), style: textTheme.bodySmall),
                  ],
                ),
              ),
              if (unread)
                Container(
                  key: Key('unread-dot-${item.id}'),
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(color: AppColors.rust, shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        spacing: 8,
        children: [
          Container(
            key: const Key('notifications-empty'),
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Color(0x33D89A3F), shape: BoxShape.circle),
            child: const Text('\u{1F514}', style: TextStyle(fontSize: 40)),
          ),
          Text(
            AppStrings.notificationsEmptyTitle,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          Text(
            AppStrings.notificationsEmptyBody,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(
              AppStrings.notificationsLoadError,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.red),
            ),
            AppButton(
              key: const Key('notifications-retry'),
              label: AppStrings.tryAgain,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
