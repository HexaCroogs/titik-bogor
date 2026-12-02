import 'package:flutter/material.dart';

import '../../../core/config/legal_info.dart';
import '../about_strings.dart';
import 'info_widgets.dart';

/// What data the app keeps, why, for how long, and what the user can do about it.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InfoPage(
      title: AboutStrings.privacyTitle,
      children: [
        Text(AboutStrings.privacyUpdated, style: textTheme.bodySmall),
        Text(AboutStrings.privacyIntro, style: textTheme.bodyMedium),
        const InfoSection(
          heading: AboutStrings.privacyDataHeading,
          bullets: AboutStrings.privacyDataBullets,
        ),
        const InfoSection(
          heading: AboutStrings.privacyLocationHeading,
          paragraphs: [AboutStrings.privacyLocationBody],
        ),
        const InfoSection(
          heading: AboutStrings.privacyUseHeading,
          bullets: AboutStrings.privacyUseBullets,
        ),
        const InfoSection(
          heading: AboutStrings.privacyPublicHeading,
          paragraphs: [AboutStrings.privacyPublicBody],
        ),
        const InfoSection(
          heading: AboutStrings.privacyThirdHeading,
          bullets: AboutStrings.privacyThirdBullets,
        ),
        const InfoSection(
          heading: AboutStrings.privacyKeepHeading,
          bullets: AboutStrings.privacyKeepBullets,
        ),
        const InfoSection(
          heading: AboutStrings.privacyRightsHeading,
          bullets: AboutStrings.privacyRightsBullets,
        ),
        const InfoSection(
          heading: AboutStrings.privacySecurityHeading,
          paragraphs: [AboutStrings.privacySecurityBody],
        ),
        const InfoSection(
          heading: AboutStrings.privacyChangesHeading,
          paragraphs: [AboutStrings.privacyChangesBody],
        ),
        if (LegalInfo.contactEmail.isNotEmpty)
          const InfoSection(
            heading: AboutStrings.privacyContactHeading,
            paragraphs: [AboutStrings.privacyContactBody, LegalInfo.contactEmail],
          ),
      ],
    );
  }
}
