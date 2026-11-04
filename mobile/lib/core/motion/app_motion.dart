import 'package:flutter/animation.dart';

/// Motion values from the design prototype.
abstract final class AppMotion {
  /// cubic-bezier(.2, .8, .2, 1): quick start, soft landing.
  static const Curve emphasized = Cubic(0.2, 0.8, 0.2, 1);

  static const Duration pageSlide = Duration(milliseconds: 380);
  static const Duration pageSlideBack = Duration(milliseconds: 340);
  static const Duration pageFade = Duration(milliseconds: 300);
  static const Duration rise = Duration(milliseconds: 450);
  static const Duration riseStagger = Duration(milliseconds: 40);
  static const Duration press = Duration(milliseconds: 120);
  static const Duration slideTrack = Duration(milliseconds: 450);
  static const Duration pop = Duration(milliseconds: 550);
  static const Duration countUp = Duration(milliseconds: 800);
  static const Duration splashMinimum = Duration(milliseconds: 1900);
}
