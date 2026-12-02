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
import '../../../core/widgets/rise_in.dart';
import 'auth_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  ApiError? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final email = _email.text.trim();

    try {
      await ref.read(authControllerProvider.notifier).register(
            name: _name.text.trim(),
            username: _username.text.trim(),
            email: email,
            password: _password.text,
          );

      // The code is on its way. The account is made when it is entered.
      if (mounted) unawaited(context.push('/register/verify', extra: email));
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
        title: AppStrings.registerTitle,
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
                    RiseIn(
                      key: const ValueKey('rise-name'),
                      index: 0,
                      child: AppTextField(
                        key: const Key('name'),
                        label: AppStrings.fullName,
                        hint: AppStrings.fullNameHint,
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        errorText: error?.fieldError('name'),
                        validator: requiredField,
                      ),
                    ),
                    RiseIn(
                      key: const ValueKey('rise-username'),
                      index: 1,
                      child: AppTextField(
                        key: const Key('username'),
                        label: AppStrings.username,
                        hint: AppStrings.usernameHint,
                        helper: AppStrings.usernameHelper,
                        controller: _username,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.newUsername],
                        errorText: error?.fieldError('username'),
                        validator: requiredField,
                      ),
                    ),
                    RiseIn(
                      key: const ValueKey('rise-email'),
                      index: 2,
                      child: AppTextField(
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
                    ),
                    RiseIn(
                      key: const ValueKey('rise-password'),
                      index: 3,
                      child: AppTextField(
                        key: const Key('password'),
                        label: AppStrings.password,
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
              label: AppStrings.registerButton,
              loading: _submitting,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
