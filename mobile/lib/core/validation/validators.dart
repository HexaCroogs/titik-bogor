String? requiredField(String? value) {
  return (value == null || value.trim().isEmpty) ? 'Required' : null;
}

String? passwordField(String? value) {
  if (value == null || value.isEmpty) return 'Required';
  if (value.length < 8) return 'At least 8 characters';
  return null;
}
