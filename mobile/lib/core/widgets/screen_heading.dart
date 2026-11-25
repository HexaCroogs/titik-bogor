import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ScreenHeading extends StatelessWidget {
  const ScreenHeading({super.key, required this.eyebrow, required this.title, this.subtitle});

  final String eyebrow;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(eyebrow.toUpperCase(), style: textTheme.labelSmall),
        Text(title, style: textTheme.headlineSmall),
        if (subtitle != null)
          Text(subtitle!, style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
      ],
    );
  }
}
