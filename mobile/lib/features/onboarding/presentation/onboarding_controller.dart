import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/onboarding_storage.dart';

/// Whether the introduction has already been seen.
class OnboardingController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(onboardingStorageProvider).isSeen();

  Future<void> complete() async {
    await ref.read(onboardingStorageProvider).markSeen();
    state = const AsyncData(true);
  }
}

final onboardingControllerProvider = AsyncNotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);
