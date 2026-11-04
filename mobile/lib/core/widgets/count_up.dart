import 'package:flutter/material.dart';

import '../motion/app_motion.dart';
import '../utils/format.dart';

/// A number that counts up from 0 to [value], like the design's stat cards.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: reduceMotion ? Duration.zero : AppMotion.countUp,
      curve: Curves.easeOutCubic,
      builder: (context, current, _) => Text(formatThousands(current.round()), style: style),
    );
  }
}
