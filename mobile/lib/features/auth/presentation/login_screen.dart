import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/rise_in.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  ApiError? _error;

  @override
  void dispose() {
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

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(email: _email.text.trim(), password: _password.text);
      // On success the router redirects to the home screen.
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
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Hero(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      RiseIn(
                        key: const ValueKey('rise-title'),
                        index: 0,
                        child: Text(AppStrings.loginTitle, style: textTheme.titleMedium),
                      ),
                      RiseIn(
                        key: const ValueKey('rise-email'),
                        index: 1,
                        child: AppTextField(
                          key: const Key('email'),
                          label: AppStrings.email,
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
                        index: 2,
                        child: AppTextField(
                          key: const Key('password'),
                          label: AppStrings.password,
                          controller: _password,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          errorText: error?.fieldError('password'),
                          validator: requiredField,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ),
                      if (error != null && error.fieldErrors.isEmpty)
                        Text(
                          error.message,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
                        ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: const Key('go-forgot'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: _submitting ? null : () => context.push('/forgot-password'),
                          child: const Text(AppStrings.forgotLink),
                        ),
                      ),
                      RiseIn(
                        key: const ValueKey('rise-button'),
                        index: 3,
                        child: AppButton(
                          key: const Key('submit'),
                          label: AppStrings.loginButton,
                          loading: _submitting,
                          onPressed: _submit,
                        ),
                      ),
                      RiseIn(
                        key: const ValueKey('rise-register'),
                        index: 4,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppStrings.noAccount,
                              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                            ),
                            TextButton(
                              key: const Key('go-register'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: _submitting ? null : () => context.push('/register'),
                              child: const Text(AppStrings.registerLink),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dark intro block at the top of the login screen.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.heroTop, AppColors.heroBottom],
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const AppLogo(color: AppColors.card),
          Text(
            AppStrings.loginEyebrow.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(color: AppColors.gold),
          ),
          Text(
            AppStrings.tagline,
            style: textTheme.headlineSmall?.copyWith(color: AppColors.card),
          ),
        ],
      ),
    );
  }
}
