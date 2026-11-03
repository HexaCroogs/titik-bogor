import 'package:flutter/material.dart';

import 'features/health/presentation/health_screen.dart';

class TitikBogorApp extends StatelessWidget {
  const TitikBogorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Titik Bogor',
      debugShowCheckedModeBanner: false,
      // Placeholder theme; the real one comes from the Figma design.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
      ),
      home: const HealthScreen(),
    );
  }
}