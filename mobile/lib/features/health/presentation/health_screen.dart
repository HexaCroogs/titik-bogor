import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../data/health_repository.dart';

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(healthStatusProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Titik Bogor')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppConfig.apiBaseUrl, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              status.when(
                loading: () => const CircularProgressIndicator(),
                error: (error, _) => Text(
                  'API unreachable\n$error',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                data: (value) => Text(
                  'API status: $value',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => ref.invalidate(healthStatusProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}