import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/motion/app_motion.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../data/profile_repository.dart';

/// Slides up from the bottom, asks for the password and deletes the account.
/// Returns true if the account was deleted.
Future<bool> showDeleteAccountSheet(BuildContext context) async {
  final deleted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    barrierColor: AppColors.ink.withValues(alpha: 0.5),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 260),
      curve: AppMotion.emphasized,
    ),
    builder: (_) => const DeleteAccountSheet(),
  );

  return deleted ?? false;
}

class DeleteAccountSheet extends ConsumerStatefulWidget {
  const DeleteAccountSheet({super.key});

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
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
    final textTheme = Theme.of(context).textTheme;
    final error = _error;

    return SafeArea(
      top: false,
      child: Padding(
        // Lift the sheet above the keyboard.
        padding: EdgeInsets.fromLTRB(16, 20, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(AppStrings.deleteTitle, style: textTheme.titleMedium),
                Text(
                  AppStrings.deleteBody,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                AppTextField(
                  key: const Key('dialog-password'),
                  label: AppStrings.password,
                  controller: _password,
                  obscureText: true,
                  errorText: error?.fieldError('password'),
                  validator: requiredField,
                ),
                if (error != null && error.fieldErrors.isEmpty)
                  Text(
                    error.message,
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.red),
                  ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AppButton(
                        key: const Key('cancel-delete'),
                        label: AppStrings.cancel,
                        ghost: true,
                        onPressed: _deleting ? null : () => Navigator.of(context).pop(false),
                      ),
                    ),
                    Expanded(
                      child: AppButton(
                        key: const Key('confirm-delete'),
                        label: AppStrings.deleteAccount,
                        danger: true,
                        loading: _deleting,
                        onPressed: _confirm,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
