import 'package:flutter/material.dart';

import '../../../../core/utils/cafe_style.dart';

/// The small coloured label with a dot (design: `.chip`).
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.slug, required this.label});

  final String slug;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(slug);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
