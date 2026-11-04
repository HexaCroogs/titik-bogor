import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_repository.dart';

class EditProfileForm extends ConsumerStatefulWidget {
  const EditProfileForm({super.key});

  @override
  ConsumerState<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  bool _saving = false;
  ApiError? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).value;
    _name = TextEditingController(text: user?.name ?? '');
    _username = TextEditingController(text: user?.username ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final user = await ref.read(profileRepositoryProvider).updateProfile(
            name: _name.text.trim(),
            username: _username.text.trim(),
          );
      ref.read(authControllerProvider.notifier).updateUser(user);
      _username.text = user.username; // the server lowercases usernames

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.profileSaved)),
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
            key: const Key('profile-name'),
            label: AppStrings.fullName,
            controller: _name,
            textCapitalization: TextCapitalization.words,
            errorText: error?.fieldError('name'),
            validator: requiredField,
          ),
          AppTextField(
            key: const Key('profile-username'),
            label: AppStrings.username,
            helper: AppStrings.usernameHelper,
            controller: _username,
            autocorrect: false,
            errorText: error?.fieldError('username'),
            validator: requiredField,
          ),
          if (error != null && error.fieldErrors.isEmpty)
            Text(
              error.message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.red),
            ),
          AppButton(
            key: const Key('profile-save'),
            label: AppStrings.save,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
