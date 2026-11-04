import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The Titik Bogor wordmark: a rust dot with a gold highlight, then the name.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 20, this.color = AppColors.ink});

  /// Font size of the name. The dot scales with it.
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dot = size * 1.6;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: dot,
          height: dot,
          decoration: const BoxDecoration(color: AppColors.rust, shape: BoxShape.circle),
          child: Align(
            alignment: const Alignment(0.2, -0.4),
            child: Container(
              width: dot * 0.31,
              height: dot * 0.31,
              decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'TitikBogor',
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: size,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
            color: color,
          ),
        ),
      ],
    );
  }
}
