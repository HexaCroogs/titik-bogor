import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/push/presentation/push_coordinator.dart';

class TitikBogorApp extends ConsumerWidget {
  const TitikBogorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Registers the phone for pushes and opens the screen a push points to.
    ref.watch(pushCoordinatorProvider);

    return MaterialApp.router(
      title: 'Titik Bogor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
