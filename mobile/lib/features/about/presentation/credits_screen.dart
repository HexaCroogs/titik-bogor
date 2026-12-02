import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../about_strings.dart';
import 'info_widgets.dart';

/// Who made the map, the places and the routes. OpenStreetMap asks for this credit.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return InfoPage(
      title: AboutStrings.creditsTitle,
      children: [
        const InfoSection(
          heading: AboutStrings.creditsMapHeading,
          paragraphs: [AboutStrings.creditsMapBody, AboutStrings.creditsMapAttribution],
        ),
        const LinkText(label: AboutStrings.creditsMapLink, url: AboutStrings.creditsMapUrl),
        const InfoSection(
          heading: AboutStrings.creditsTilesHeading,
          paragraphs: [AboutStrings.creditsTilesBody, AppConfig.tileAttribution],
        ),
        const LinkText(label: AppConfig.tileAttributionUrl, url: AppConfig.tileAttributionUrl),
        const InfoSection(
          heading: AboutStrings.creditsRouteHeading,
          paragraphs: [AboutStrings.creditsRouteBody],
        ),
        const LinkText(label: AboutStrings.creditsRouteLink, url: AboutStrings.creditsRouteUrl),
        const InfoSection(
          heading: AboutStrings.creditsPushHeading,
          paragraphs: [AboutStrings.creditsPushBody],
        ),
        const InfoSection(
          heading: AboutStrings.creditsFontsHeading,
          paragraphs: [AboutStrings.creditsFontsBody],
        ),
        const InfoSection(
          heading: AboutStrings.creditsLibrariesHeading,
          paragraphs: [AboutStrings.creditsLibrariesBody],
        ),
        OutlinedButton(
          key: const Key('show-licenses'),
          onPressed: () => showLicensePage(
            context: context,
            applicationName: AppStrings.appName,
          ),
          child: const Text(AboutStrings.licensesButton),
        ),
      ],
    );
  }
}
