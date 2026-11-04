import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../motion/app_motion.dart';

/// Keeps the splash screen up for a moment at launch so the intro is visible,
/// even when the session check finishes instantly.
final splashMinimumProvider = FutureProvider<void>((ref) {
  return Future<void>.delayed(AppMotion.splashMinimum);
});
