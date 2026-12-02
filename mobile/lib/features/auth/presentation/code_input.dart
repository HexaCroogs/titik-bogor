import '../../../core/l10n/app_strings.dart';

/// The code from the email: exactly six digits. People paste it with spaces, so those are ignored.
String cleanCode(String? input) => (input ?? '').replaceAll(RegExp(r'\s'), '');

String? codeField(String? value) {
  return RegExp(r'^\d{6}$').hasMatch(cleanCode(value)) ? null : AppStrings.codeInvalid;
}
