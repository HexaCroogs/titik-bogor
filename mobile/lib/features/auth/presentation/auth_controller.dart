import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/storage/token_storage.dart';
import '../../push/presentation/push_registration.dart';
import '../data/app_user.dart';
import '../data/auth_repository.dart';
import '../data/email_code_repository.dart';
import 'verify_prompt.dart';

/// Who is signed in: `null` means signed out.
///
/// On startup it restores the session from the stored token. Login and
/// register errors are thrown to the calling screen so it can show them.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final tokens = ref.read(tokenStorageProvider);

    if (await tokens.read() == null) {
      return null;
    }

    try {
      return await ref.read(authRepositoryProvider).fetchMe(handleExpiryLocally: true);
    } on ApiError catch (e) {
      if (e.isUnauthenticated) {
        // The token expired or was revoked: start signed out.
        await tokens.clear();
        return null;
      }
      // Network or server trouble: keep the token and surface the error.
      rethrow;
    }
  }

  Future<void> login({required String email, required String password}) async {
    final user = await ref.read(authRepositoryProvider).login(email: email, password: password);
    state = AsyncData(user);
  }

  /// Step one of signing up. The server emails a code; nobody is signed in and no account
  /// exists until [confirmRegistration] succeeds.
  Future<void> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    await ref.read(authRepositoryProvider).register(
          name: name,
          username: username,
          email: email,
          password: password,
        );
    // The code screen counts down the "send again" button from now.
    ref.read(verifyPromptProvider.notifier).codeSent();
  }

  /// Step two: the right code makes the account, and the router moves on to the home screen.
  Future<void> confirmRegistration({required String email, required String code}) async {
    final user = await ref.read(authRepositoryProvider).confirmRegistration(email: email, code: code);
    state = AsyncData(user);
  }

  Future<void> resendRegistrationCode(String email) {
    return ref.read(authRepositoryProvider).resendRegistrationCode(email);
  }

  /// Checks the emailed code. On success the user is verified and the app moves on.
  Future<void> verifyEmail(String code) async {
    final user = await ref.read(emailCodeRepositoryProvider).verifyEmail(code);
    state = AsyncData(user);
  }

  Future<void> resendVerification() => ref.read(emailCodeRepositoryProvider).resendVerification();

  Future<void> logout() async {
    // Take this phone off the account while the token still works.
    await ref.read(pushRegistrationProvider).unregister();
    await ref.read(authRepositoryProvider).logout();
    ref.read(verifyPromptProvider.notifier).reset();
    state = const AsyncData(null);
  }

  /// Replaces the signed-in user, e.g. after editing the profile.
  void updateUser(AppUser user) {
    state = AsyncData(user);
  }

  /// Ends the session locally without calling the server
  /// (used after the account was deleted).
  Future<void> clearSession() async {
    // The server already removed this account's phones with the account.
    await ref.read(pushRegistrationProvider).forget();
    await ref.read(tokenStorageProvider).clear();
    ref.read(verifyPromptProvider.notifier).reset();
    state = const AsyncData(null);
  }

  /// Reloads the signed-in user from the server, for example after earning points.
  Future<void> refreshUser() async {
    final user = await ref.read(authRepositoryProvider).fetchMe(handleExpiryLocally: true);
    state = AsyncData(user);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);
