class AppConfig {
  const AppConfig._();

  /// Injected at build time via --dart-define-from-file=env/dev.json.
  /// The default works for the Android emulator (10.0.2.2 = your PC).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// Where the map tiles come from. The default is OpenStreetMap's public
  /// server, which is fine for development. Before release, point this at a
  /// tile provider (and add its API key to the address).
  static const String tileUrlTemplate = String.fromEnvironment(
    'TILE_URL_TEMPLATE',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// The credit shown on the map. If you switch tile provider, add its credit here.
  static const String tileAttribution = String.fromEnvironment(
    'TILE_ATTRIBUTION',
    defaultValue: '\u00A9 OpenStreetMap contributors',
  );

  static const String tileAttributionUrl = String.fromEnvironment(
    'TILE_ATTRIBUTION_URL',
    defaultValue: 'https://www.openstreetmap.org/copyright',
  );

  /// Identifies this app to the tile server, as the tile policy requires.
  static const String applicationId = 'com.titikbogor.titik_bogor';
}
