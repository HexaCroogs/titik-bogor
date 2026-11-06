import 'package:flutter/painting.dart';

import '../theme/app_colors.dart';

/// The colour of a category's chip and pin.
Color categoryColor(String slug) {
  switch (slug) {
    case 'warkop':
      return AppColors.green;
    case 'warmindo':
      return const Color(0xFFCF9522);
    case 'lainnya':
      return const Color(0xFF5F7488);
    default:
      return AppColors.rust;
  }
}

const _gradients = <List<Color>>[
  [Color(0xFF6B5544), Color(0xFFB8481F)],
  [Color(0xFF4A3A2E), Color(0xFFD89A3F)],
  [Color(0xFF3F5B41), Color(0xFFB8481F)],
  [Color(0xFFCF9522), Color(0xFF6B5544)],
  [Color(0xFF5F7488), Color(0xFF241B14)],
  [Color(0xFF6B5544), Color(0xFF5F7488)],
];

/// A stand-in "photo" until cafes have real pictures. The same cafe always
/// gets the same gradient.
LinearGradient cafeGradient(int id) {
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: _gradients[id % _gradients.length],
  );
}
