import 'package:flutter/material.dart';

import '../motion/app_motion.dart';
import '../theme/app_colors.dart';

/// A thin progress bar that fills from empty to [value] (0 to 1).
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SizedBox(
      height: 6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.line,
          borderRadius: BorderRadius.circular(3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
              duration: reduceMotion ? Duration.zero : const Duration(seconds: 1),
              curve: AppMotion.emphasized,
              builder: (context, current, _) => FractionallySizedBox(
                widthFactor: current,
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.gold),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
