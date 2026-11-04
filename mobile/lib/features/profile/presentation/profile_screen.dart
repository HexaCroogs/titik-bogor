import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import 'change_password_form.dart';
import 'delete_account_dialog.dart';
import 'edit_profile_form.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    // The router sends signed-out users to login; this is just a safety net.
    if (user == null) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    key: const Key('profile-header'),
                    children: [
                      Text(user.name, style: theme.textTheme.headlineSmall),
                      Text('@${user.username}'),
                      Text(user.email),
                      const SizedBox(height: 8),
                      Text('${user.totalPoints} points · ${user.totalCheckins} check-ins'),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Text('Edit profile', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  const EditProfileForm(),
                  const SizedBox(height: 32),
                  Text('Change password', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  const ChangePasswordForm(),
                  const SizedBox(height: 32),
                  OutlinedButton(
                    key: const Key('profile-logout'),
                    onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                    child: const Text('Log out'),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    key: const Key('delete-account'),
                    style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                    onPressed: () async {
                      final deleted = await showDeleteAccountDialog(context);
                      if (deleted) {
                        await ref.read(authControllerProvider.notifier).clearSession();
                      }
                    },
                    child: const Text('Delete account'),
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
