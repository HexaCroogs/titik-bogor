import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(
    ProviderScope(
      // Riverpod 3 retries failed providers automatically.
      // We turn that off so errors show up immediately.
      retry: (retryCount, error) => null,
      child: const TitikBogorApp(),
    ),
  );
}