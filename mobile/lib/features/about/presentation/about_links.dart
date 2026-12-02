import 'package:flutter/material.dart';

import '../about_strings.dart';
import 'credits_screen.dart';
import 'privacy_policy_screen.dart';

/// The "Tentang aplikasi" card on the profile: credits and the privacy policy.
class AboutLinks extends StatelessWidget {
  const AboutLinks({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            key: const Key('about-credits'),
            title: const Text(AboutStrings.creditsTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const CreditsScreen()),
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('about-privacy'),
            title: const Text(AboutStrings.privacyTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const PrivacyPolicyScreen()),
          ),
        ],
      ),
    );
  }
}
