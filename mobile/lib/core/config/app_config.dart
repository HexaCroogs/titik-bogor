class AppConfig {
  const AppConfig._();

  /// Injected at build time via --dart-define-from-file=env/dev.json.
  /// The default works for the Android emulator (10.0.2.2 = your PC).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );
}