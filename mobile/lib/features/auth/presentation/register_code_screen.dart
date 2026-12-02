import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

/// Last step of signing up: the code from the email. The account does not exist until this
/// works, so going back and leaving costs nothing and keeps the username free.
class RegisterCodeScreen extends ConsumerStatefulWidget {
  const RegisterCodeScreen({super.key, required this.email});

  /// The address the code went to, passed on from the sign-up form.
  final String email;

  @override
  ConsumerState<RegisterCodeScreen> createState() => _RegisterCodeScreenState();
}

class _RegisterCodeScreenState extends ConsumerState<RegisterCodeScreen> {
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

    // The router moves on as soon as the account exists, so keep what the snackbar needs.
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).confirmRegistration(
            email: widget.email,
            code: cleanCode(_code.text),
          );
      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.accountCreated)));
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// How long the "send again" button still has to wait after the code sent a moment ago.
  int _initialWait() {
    final sentAt = ref.read(verifyPromptProvider);
    if (sentAt == null) return 0;

    final left = CodeResendButton.cooldownSeconds - DateTime.now().difference(sentAt).inSeconds;

    return left.clamp(0, CodeResendButton.cooldownSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final error = _error;

    return Scaffold(
      appBar: AppHeader(
        title: AppStrings.registerCodeTitle,
        onBack: () => context.canPop() ? context.pop() : context.go('/register'),
      ),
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
                    Text(AppStrings.registerCodeBody(widget.email), style: textTheme.bodyMedium),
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
                        key: const Key('register-code-error'),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
                      ),
                    CodeResendButton(
                      initialSeconds: _initialWait(),
                      onResend: () =>
                          ref.read(authControllerProvider.notifier).resendRegistrationCode(widget.email),
                    ),
                    Text(
                      AppStrings.registerCodeWrongEmail,
                      key: const Key('register-wrong-email'),
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          BottomActionBar(
            child: AppButton(
              key: const Key('submit'),
              label: AppStrings.registerCodeButton,
              loading: _submitting,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
