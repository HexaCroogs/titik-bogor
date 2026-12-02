import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// A page of plain text with a back arrow, used by the credits and privacy pages.
class InfoPage extends StatelessWidget {
  const InfoPage({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 18,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// A heading with paragraphs and/or bullet points under it.
class InfoSection extends StatelessWidget {
  const InfoSection({
    super.key,
    required this.heading,
    this.paragraphs = const [],
    this.bullets = const [],
  });

  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(heading, style: textTheme.titleMedium),
        for (final paragraph in paragraphs) Text(paragraph, style: textTheme.bodyMedium),
        for (final bullet in bullets)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text('•', style: textTheme.bodyMedium),
              Expanded(child: Text(bullet, style: textTheme.bodyMedium)),
            ],
          ),
      ],
    );
  }
}

/// Underlined text that opens [url] in the browser.
class LinkText extends StatelessWidget {
  const LinkText({super.key, required this.label, required this.url});

  final String label;
  final String url;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;

    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }

    if (!opened) {
      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.cannotOpen)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.rust,
          decoration: TextDecoration.underline,
        );

    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(label, style: style),
        ),
      ),
    );
  }
}
