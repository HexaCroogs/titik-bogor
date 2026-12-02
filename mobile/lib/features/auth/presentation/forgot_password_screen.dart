import 'dart:async';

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

/// First step of "Lupa password": the email that should get the reset code.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _submitting = false;
  ApiError? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _email.text.trim();

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(emailCodeRepositoryProvider).forgotPassword(email);

      // The server answers the same for every address, so always go on.
      if (mounted) unawaited(context.push('/reset-password', extra: email));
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
        title: AppStrings.forgotTitle,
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
                    Text(AppStrings.forgotBody, style: textTheme.bodyMedium),
                    AppTextField(
                      key: const Key('email'),
                      label: AppStrings.email,
                      hint: AppStrings.emailHint,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      errorText: error?.fieldError('email'),
                      validator: requiredField,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (error != null && error.fieldErrors.isEmpty)
                      Text(
                        error.message,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
                      ),
                  ],
                ),
              ),
            ),
          ),
          BottomActionBar(
            child: AppButton(
              key: const Key('submit'),
              label: AppStrings.forgotButton,
              loading: _submitting,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
