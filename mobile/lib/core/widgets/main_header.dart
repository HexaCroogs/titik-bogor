import 'package:flutter/material.dart';

import '../../features/notifications/presentation/notification_bell.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import 'app_avatar.dart';
import 'app_logo.dart';

/// The design's main header: logo on the left, then the notification bell and
/// the avatar button on the right.
class MainHeader extends StatelessWidget implements PreferredSizeWidget {
  const MainHeader({super.key, required this.initials, required this.onProfile});

  final String initials;
  final VoidCallback onProfile;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bg,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 12,
                children: [
                  const AppLogo(),
                  const Spacer(),
                  const NotificationBell(),
                  InkWell(
                    key: const Key('go-profile'),
                    customBorder: const CircleBorder(),
                    onTap: onProfile,
                    child: Semantics(
                      label: AppStrings.profileTitle,
                      button: true,
                      child: AppAvatar(initials: initials),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
