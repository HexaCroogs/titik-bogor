import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Round avatar with the user's initials.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.initials,
    this.size = 32,
    this.onLight = false,
  });

  final String initials;
  final double size;

  /// Light circle with rust text, for use on the gradient profile card.
  final bool onLight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onLight ? AppColors.card : AppColors.rust,
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: 'Fraunces',
          fontWeight: FontWeight.w600,
          fontSize: size >= 48 ? 18 : 12,
          color: onLight ? AppColors.rust : AppColors.card,
        ),
      ),
    );
  }
}
