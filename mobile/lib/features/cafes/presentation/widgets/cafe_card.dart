import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/utils/cafe_style.dart';
import '../../../../core/utils/format.dart';
import '../../data/cafe_models.dart';
import 'category_chip.dart';

/// One cafe in a list (design: `.card.pl`).
class CafeCard extends StatelessWidget {
  const CafeCard({super.key, required this.cafe, this.onTap});

  final Cafe cafe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final rating = cafe.hasRatings
        ? '\u2605 ${cafe.ratingAvg.toStringAsFixed(1).replaceAll('.', ',')} (${cafe.ratingCount})'
        : AppStrings.noReviews;
    final distance = cafe.distanceM;
    final meta = distance == null ? rating : '$rating \u00B7 ${formatDistance(distance)}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  gradient: cafeGradient(cafe.id),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    CategoryChip(slug: cafe.category.slug, label: cafe.category.name),
                    Text(
                      cafe.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(color: textTheme.bodyMedium?.color),
                    ),
                    if (cafe.address != null)
                      Text(
                        cafe.address!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    Text(meta, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
