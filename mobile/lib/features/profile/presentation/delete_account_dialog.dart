import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/validation/validators.dart';
import '../data/profile_repository.dart';

/// Asks for the password and deletes the account on the server.
/// Returns true if the account was deleted.
Future<bool> showDeleteAccountDialog(BuildContext context) async {
  final deleted = await showDialog<bool>(
    context: context,
    builder: (_) => const DeleteAccountDialog(),
  );
  return deleted ?? false;
}

class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _deleting = false;
  ApiError? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _deleting = true;
      _error = null;
    });

    try {
      await ref.read(profileRepositoryProvider).deleteAccount(password: _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _deleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: const Text('Delete account?'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your account and cannot be undone. '
              'Enter your password to confirm.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('dialog-password'),
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password',
                errorText: error?.fieldError('password'),
              ),
              validator: requiredField,
            ),
            if (error != null && error.fieldErrors.isEmpty) ...[
              const SizedBox(height: 12),
              Text(
                error.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('cancel-delete'),
          onPressed: _deleting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm-delete'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: _deleting ? null : _confirm,
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}
