import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../motion/app_motion.dart';
import '../theme/app_colors.dart';

/// Five stars showing a rating from 1 to 5. Read only.
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 16});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.starCount(rating),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var star = 1; star <= 5; star++)
            Icon(
              star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
              size: size,
              color: star <= rating ? AppColors.gold : AppColors.line,
            ),
        ],
      ),
    );
  }
}

/// Five stars to tap. The star you chose grows a little. [onChanged] is null
/// while the picker is switched off (for example while a review is being sent).
class StarPicker extends StatelessWidget {
  const StarPicker({
    super.key,
    required this.rating,
    required this.onChanged,
    this.keyPrefix = 'star',
  });

  final int rating;
  final ValueChanged<int>? onChanged;

  /// The stars get the keys `$keyPrefix-1` to `$keyPrefix-5`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var star = 1; star <= 5; star++)
          Semantics(
            button: true,
            selected: star == rating,
            label: AppStrings.starCount(star),
            excludeSemantics: true,
            child: InkResponse(
              key: Key('$keyPrefix-$star'),
              radius: 28,
              onTap: onChanged == null ? null : () => onChanged(star),
              child: SizedBox(
                width: 48,
                height: 48,
                child: AnimatedScale(
                  scale: star == rating ? 1.15 : 1,
                  duration: AppMotion.press,
                  curve: Curves.easeOut,
                  child: Icon(
                    star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 36,
                    color: star <= rating ? AppColors.gold : AppColors.line,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
