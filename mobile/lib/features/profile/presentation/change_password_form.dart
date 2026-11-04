import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../data/profile_repository.dart';

class ChangePasswordForm extends ConsumerStatefulWidget {
  const ChangePasswordForm({super.key});

  @override
  ConsumerState<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  bool _saving = false;
  ApiError? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(profileRepositoryProvider).changePassword(
            currentPassword: _current.text,
            newPassword: _new.text,
          );

      _current.clear();
      _new.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.passwordChanged)),
        );
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          AppTextField(
            key: const Key('current-password'),
            label: AppStrings.currentPassword,
            controller: _current,
            obscureText: true,
            errorText: error?.fieldError('current_password'),
            validator: requiredField,
          ),
          AppTextField(
            key: const Key('new-password'),
            label: AppStrings.newPassword,
            helper: AppStrings.passwordHelper,
            controller: _new,
            obscureText: true,
            errorText: error?.fieldError('password'),
            validator: passwordField,
          ),
          if (error != null && error.fieldErrors.isEmpty)
            Text(
              error.message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.red),
            ),
          AppButton(
            key: const Key('password-save'),
            label: AppStrings.changePassword,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
