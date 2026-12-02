import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../data/email_code_repository.dart';
import 'code_input.dart';
import 'widgets/code_resend_button.dart';

/// Second step of "Lupa password": the code from the email and a new password.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.email = ''});

  /// The address the code went to, passed on from the previous screen.
  final String email;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  ApiError? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(emailCodeRepositoryProvider).resetPassword(
            email: _email.text.trim(),
            code: cleanCode(_code.text),
            password: _password.text,
          );

      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.passwordReset)));

      // Every old session was signed out by the server, so the user signs in again.
      if (mounted) context.go('/login');
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final error = _error;

    return Scaffold(
      appBar: AppHeader(
        title: AppStrings.resetTitle,
        onBack: () => context.canPop() ? context.pop() : context.go('/login'),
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
                    Text(AppStrings.resetBody, style: textTheme.bodyMedium),
                    AppTextField(
                      key: const Key('email'),
                      label: AppStrings.email,
                      hint: AppStrings.emailHint,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      errorText: error?.fieldError('email'),
                      validator: requiredField,
                    ),
                    AppTextField(
                      key: const Key('code'),
                      label: AppStrings.codeLabel,
                      hint: AppStrings.codeHint,
                      controller: _code,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      errorText: error?.fieldError('code'),
                      validator: codeField,
                    ),
                    AppTextField(
                      key: const Key('password'),
                      label: AppStrings.newPassword,
                      hint: AppStrings.passwordHint,
                      helper: AppStrings.passwordHelper,
                      controller: _password,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      errorText: error?.fieldError('password'),
                      validator: passwordField,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (error != null && error.fieldErrors.isEmpty)
                      Text(
                        error.message,
                        key: const Key('reset-error'),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
                      ),
                    CodeResendButton(
                      // The code was sent a moment ago on the previous screen.
                      initialSeconds: CodeResendButton.cooldownSeconds,
                      onResend: () =>
                          ref.read(emailCodeRepositoryProvider).forgotPassword(_email.text.trim()),
                    ),
                  ],
                ),
              ),
            ),
          ),
          BottomActionBar(
            child: AppButton(
              key: const Key('submit'),
              label: AppStrings.resetButton,
              loading: _submitting,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
