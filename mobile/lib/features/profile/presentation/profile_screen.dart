import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_segmented.dart';
import '../../../core/widgets/count_up.dart';
import '../../../core/widgets/rise_in.dart';
import '../../about/presentation/about_links.dart';
import '../../auth/data/app_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../checkins/presentation/check_in_history.dart';
import 'change_password_form.dart';
import 'delete_account_sheet.dart';
import 'edit_profile_form.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  /// 0 = history (as in the design), 1 = edit profile, 2 = security.
  int _tab = 0;

  Future<void> _deleteAccount() async {
    final deleted = await showDeleteAccountSheet(context);

    if (deleted) {
      // The account is gone on the server; end the session locally.
      await ref.read(authControllerProvider.notifier).clearSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).value;

    // The router sends signed-out users to login; this is just a safety net.
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: const AppHeader(title: AppStrings.profileTitle),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              RiseIn(
                key: const ValueKey('rise-card'),
                index: 0,
                child: _ProfileCard(key: const Key('profile-header'), user: user),
              ),
              RiseIn(
                key: const ValueKey('rise-stats'),
                index: 1,
                child: Column(
                  spacing: 12,
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: _StatCard(
                            key: const Key('stat-points'),
                            emoji: '\u{1F3C6}',
                            value: user.totalPoints,
                            label: AppStrings.statPoints,
                          ),
                        ),
                        Expanded(
                          child: _StatCard(
                            key: const Key('stat-rank'),
                            emoji: '\u{1F4C8}',
                            text: user.rank == null ? '\u2013' : '#${user.rank}',
                            label: AppStrings.statRank,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: _StatCard(
                            key: const Key('stat-checkins'),
                            emoji: '\u{2615}',
                            value: user.totalCheckins,
                            label: AppStrings.statCheckins,
                          ),
                        ),
                        Expanded(
                          child: _StatCard(
                            key: const Key('stat-badges'),
                            emoji: '\u{1F396}\u{FE0F}',
                            value: user.badgesCount,
                            label: AppStrings.statBadges,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              RiseIn(
                key: const ValueKey('rise-tabs'),
                index: 2,
                child: AppSegmented(
                  labels: const [AppStrings.tabHistory, AppStrings.tabEdit, AppStrings.tabSecurity],
                  index: _tab,
                  onChanged: (index) => setState(() => _tab = index),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: KeyedSubtree(
                  key: ValueKey(_tab),
                  child: switch (_tab) {
                    0 => const CheckInHistoryList(),
                    1 => _editTab(),
                    _ => _securityTab(),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _editTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const EditProfileForm(),
        AppButton(
          key: const Key('profile-logout'),
          label: AppStrings.logout,
          ghost: true,
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
        ),
        const AboutLinks(),
      ],
    );
  }

  Widget _securityTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const ChangePasswordForm(),
        Align(
          child: TextButton(
            key: const Key('delete-account'),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: _deleteAccount,
            child: const Text(AppStrings.deleteAccount),
          ),
        ),
      ],
    );
  }
}

/// The gradient card with the avatar, name and username.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final createdAt = user.createdAt;
    final joined = createdAt == null ? '' : ' \u00B7 ${AppStrings.joined} ${monthYear(createdAt)}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.rust, AppColors.gold],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 12,
        children: [
          AppAvatar(initials: user.initials, size: 56, onLight: true),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: textTheme.titleMedium?.copyWith(color: AppColors.card),
                ),
                Text(
                  '@${user.username}$joined',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.card),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({super.key, required this.emoji, required this.label, this.value, this.text})
      : assert(value != null || text != null, 'Give a number or a text');

  final String emoji;
  final String label;

  /// A number that counts up from 0.
  final int? value;

  /// Or a fixed text, such as "#42".
  final String? text;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 24,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            if (value != null) CountUp(value: value!, style: style) else Text(text!, style: style),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
