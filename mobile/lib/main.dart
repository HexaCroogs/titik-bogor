import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/release_check.dart';
import 'core/push/firebase_push_service.dart';
import 'core/push/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A release build that still has development settings must not run (see ReleaseCheck).
  final configProblems = ReleaseCheck.currentProblems();
  if (configProblems.isNotEmpty) {
    runApp(ConfigProblemApp(problems: configProblems));
    return;
  }

  // Push is a bonus: without Firebase the app runs the same, only without pushes.
  PushService push = const DisabledPushService();

  try {
    await Firebase.initializeApp();
    push = FirebasePushService();
  } on Exception catch (error) {
    debugPrint('Push is off: $error');
  }

  runApp(
    ProviderScope(
      // Riverpod 3 retries failed providers automatically.
      // We turn that off so errors show up immediately.
      retry: (retryCount, error) => null,
      overrides: [pushServiceProvider.overrideWithValue(push)],
      child: const TitikBogorApp(),
    ),
  );
}
