import 'package:flutter_riverpod/flutter_riverpod.dart';

/// When a verification code was last sent by signing up, so the "send again" button on the verify
/// screen can count down from there instead of starting at zero.
class VerifyPromptController extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void codeSent() {
    state = DateTime.now();
  }

  /// Signing out starts it all over for the next person.
  void reset() {
    state = null;
  }
}

final verifyPromptProvider = NotifierProvider<VerifyPromptController, DateTime?>(
  VerifyPromptController.new,
);
