import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import 'notification_list_controller.dart';

/// The bell in the main header: opens the inbox, and shows how many
/// notifications are unread. The count loads again when the app comes back to
/// the foreground.
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(unreadNotificationsProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(unreadNotificationsProvider).value ?? 0;

    return Semantics(
      label: count > 0 ? AppStrings.notificationsUnread(count) : AppStrings.notificationsTitle,
      button: true,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AppColors.card,
            shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
            child: InkWell(
              key: const Key('open-notifications'),
              customBorder: const CircleBorder(),
              onTap: () => context.push('/notifications'),
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(Icons.notifications_none_rounded, size: 20, color: AppColors.ink),
              ),
            ),
          ),
          if (count > 0)
            Positioned(
              top: -4,
              right: -4,
              child: IgnorePointer(child: _CountBadge(count: count)),
            ),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('notification-count'),
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.rust,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.bg, width: 1.5),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.card,
          height: 1.1,
        ),
      ),
    );
  }
}
