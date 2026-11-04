import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';

class TitikBogorApp extends ConsumerWidget {
  const TitikBogorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Titik Bogor',
      debugShowCheckedModeBanner: false,
      // Placeholder theme; the real one comes from the Figma design.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
