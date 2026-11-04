import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the introduction was already shown on this device.
class OnboardingStorage {
  const OnboardingStorage();

  static const _key = 'onboarding_seen';

  Future<bool> isSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}

final onboardingStorageProvider = Provider<OnboardingStorage>((ref) {
  return const OnboardingStorage();
});
