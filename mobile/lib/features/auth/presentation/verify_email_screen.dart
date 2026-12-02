import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import 'auth_controller.dart';
import 'code_input.dart';
import 'verify_prompt.dart';
import 'widgets/code_resend_button.dart';

/// Asks for the 6-digit code that was emailed. Shown right after signing up or signing in
/// with an unverified email, and whenever the user taps "Verifikasi email".
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _submitting = false;
  ApiError? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // The router moves on as soon as the user is verified, so keep what the snackbar needs.
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).verifyEmail(cleanCode(_code.text));
      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.verifyDone)));
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Wrong address, or a different account: sign out and start again.
  Future<void> _logout() => ref.read(authControllerProvider.notifier).logout();

  /// How long the "send again" button still has to wait after the code sent when signing up.
  int _initialWait() {
    final sentAt = ref.read(verifyPromptProvider);
    if (sentAt == null) return 0;

    final left = CodeResendButton.cooldownSeconds - DateTime.now().difference(sentAt).inSeconds;

    return left.clamp(0, CodeResendButton.cooldownSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).value;

    // The router sends signed-out users to login; this is just a safety net.
    if (user == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final error = _error;

    return Scaffold(
      appBar: const AppHeader(title: AppStrings.verifyTitle),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    Text(AppStrings.verifyBody(user.email), style: textTheme.bodyMedium),
                    AppTextField(
                      key: const Key('code'),
                      label: AppStrings.codeLabel,
                      hint: AppStrings.codeHint,
                      controller: _code,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      errorText: error?.fieldError('code'),
                      validator: codeField,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (error != null && error.fieldErrors.isEmpty)
                      Text(
                        error.message,
                        key: const Key('verify-error'),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
                      ),
                    CodeResendButton(
                      initialSeconds: _initialWait(),
                      onResend: () => ref.read(authControllerProvider.notifier).resendVerification(),
                    ),
                    Text(
                      AppStrings.verifyWrongEmail,
                      key: const Key('verify-wrong-email'),
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          BottomActionBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                AppButton(
                  key: const Key('submit'),
                  label: AppStrings.verifyButton,
                  loading: _submitting,
                  onPressed: _submit,
                ),
                TextButton(
                  key: const Key('verify-logout'),
                  onPressed: _submitting ? null : _logout,
                  child: const Text(AppStrings.verifyLogout),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
