import '../l10n/app_strings.dart';

String? requiredField(String? value) {
  return (value == null || value.trim().isEmpty) ? AppStrings.fieldRequired : null;
}

String? passwordField(String? value) {
  if (value == null || value.isEmpty) return AppStrings.fieldRequired;
  if (value.length < 8) return AppStrings.passwordTooShort;
  return null;
}
