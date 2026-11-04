import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/validation/validators.dart';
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
          const SnackBar(
            content: Text('Password changed. Your other devices were signed out.'),
          ),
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
        children: [
          TextFormField(
            key: const Key('current-password'),
            controller: _current,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Current password',
              errorText: error?.fieldError('current_password'),
            ),
            validator: requiredField,
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('new-password'),
            controller: _new,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'New password',
              helperText: 'At least 8 characters, with letters and numbers',
              errorText: error?.fieldError('password'),
            ),
            validator: passwordField,
          ),
          if (error != null && error.fieldErrors.isEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error.message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('password-save'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Change password'),
          ),
        ],
      ),
    );
  }
}
