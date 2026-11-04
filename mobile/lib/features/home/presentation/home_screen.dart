import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/auth_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).value;

    // The router sends signed-out users to login; this is just a safety net.
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Titik Bogor')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hello, ${user.name}', style: Theme.of(context).textTheme.headlineSmall),
            Text('@${user.username}'),
            const SizedBox(height: 8),
            Text('${user.totalPoints} points'),
            const SizedBox(height: 24),
            FilledButton.tonal(
              key: const Key('go-profile'),
              onPressed: () => context.push('/profile'),
              child: const Text('Profile'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('logout'),
              onPressed: () => ref.read(authControllerProvider.notifier).logout(),
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}
