import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/main_header.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../cafes/presentation/explore_screen.dart';

/// The home screen is the explore screen.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    // The router sends signed-out users to login; this is just a safety net.
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: MainHeader(
        initials: user.initials,
        onProfile: () => context.push('/profile'),
      ),
      body: const ExploreScreen(),
    );
  }
}
