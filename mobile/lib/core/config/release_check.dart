import 'package:flutter/material.dart';

import 'app_config.dart';
import 'legal_info.dart';

/// Stops a release build that still carries development settings.
///
/// An `http://` API address would send passwords in the clear (and Android blocks it anyway),
/// and OpenStreetMap's public tile server must not serve a published app. Debug and profile
/// builds are never checked, so day-to-day work is not affected.
abstract final class ReleaseCheck {
  /// True in a release build; the same switch Flutter's own `kReleaseMode` uses.
  static const bool _isRelease = bool.fromEnvironment('dart.vm.product');

  static const String _osmDefaultAttribution = '\u00A9 OpenStreetMap contributors';

  /// What is wrong with these settings. Empty when they are fit for a release.
  static List<String> problems({
    required String apiBaseUrl,
    required String tileUrlTemplate,
    required String tileAttribution,
    required String contactEmail,
  }) {
    final found = <String>[];

    if (!apiBaseUrl.startsWith('https://')) {
      found.add('API_BASE_URL must start with https:// (it is "$apiBaseUrl").');
    }

    final usesOpenStreetMapServer = tileUrlTemplate.contains('openstreetmap.org');
    if (usesOpenStreetMapServer) {
      found.add(
        'TILE_URL_TEMPLATE points to the public OpenStreetMap server, which is for '
        'development only. Use a tile provider with a key.',
      );
    } else {
      if (!tileUrlTemplate.startsWith('https://')) {
        found.add('TILE_URL_TEMPLATE must start with https://.');
      }
      if (!tileUrlTemplate.contains('{z}') ||
          !tileUrlTemplate.contains('{x}') ||
          !tileUrlTemplate.contains('{y}')) {
        found.add('TILE_URL_TEMPLATE must contain {z}, {x} and {y}.');
      }
      if (tileAttribution.trim().isEmpty || tileAttribution == _osmDefaultAttribution) {
        found.add('TILE_ATTRIBUTION must give credit to the tile provider.');
      }
    }

    if (!contactEmail.contains('@')) {
      found.add('CONTACT_EMAIL must be set: the privacy page shows it.');
    }

    return found;
  }

  /// The problems of this build. Always empty unless it is a release build.
  static List<String> currentProblems() {
    if (!_isRelease) {
      return const <String>[];
    }
    return problems(
      apiBaseUrl: AppConfig.apiBaseUrl,
      tileUrlTemplate: AppConfig.tileUrlTemplate,
      tileAttribution: AppConfig.tileAttribution,
      contactEmail: LegalInfo.contactEmail,
    );
  }
}

/// Shown instead of the app when [ReleaseCheck] finds a problem, so a wrongly built release
/// is noticed on the first launch and never reaches users.
class ConfigProblemApp extends StatelessWidget {
  const ConfigProblemApp({super.key, required this.problems});

  final List<String> problems;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'This build is not ready for release',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text('Build it again with --dart-define-from-file=env/prod.json. To fix:'),
              const SizedBox(height: 12),
              for (final problem in problems)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('\u2022 $problem'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
