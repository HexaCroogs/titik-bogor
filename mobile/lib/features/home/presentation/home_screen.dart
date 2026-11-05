import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_header.dart';
import '../../auth/presentation/auth_controller.dart';
import 'location_check_card.dart';

/// Placeholder home. The map and place list arrive in Step 26.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    // The router sends signed-out users to login; this is just a safety net.
    if (user == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: MainHeader(
        initials: user.initials,
        onProfile: () => context.push('/profile'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Text(
                AppStrings.homeGreeting(user.name),
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              Text(
                '@${user.username}',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              Text(AppStrings.homePoints(user.totalPoints), style: textTheme.bodyMedium),
              const SizedBox(height: 16),
              Text(
                AppStrings.homeComingSoon,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              const LocationCheckCard(),
            ],
          ),
        ),
      ),
    );
  }
}
