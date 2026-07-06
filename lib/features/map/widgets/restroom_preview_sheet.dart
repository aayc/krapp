import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/restroom.dart';
import '../../common/delight.dart';
import '../../common/star_rating.dart';

/// Compact sheet shown when a map pin is tapped. Gives just enough to decide
/// whether to open the full detail screen.
class RestroomPreviewSheet extends StatelessWidget {
  const RestroomPreviewSheet({
    super.key,
    required this.restroom,
    required this.onViewDetails,
  });

  final Restroom restroom;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PopIn(
                  from: 0.5,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      restroom.category.icon,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restroom.name.isEmpty
                            ? restroom.category.label
                            : restroom.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        restroom.category.label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                StarRatingDisplay(rating: restroom.averageRating),
                const SizedBox(width: 8),
                Text(
                  Formatters.rating(
                    restroom.averageRating,
                    restroom.reviewCount,
                  ),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(width: 6),
                Text(
                  restroom.hasReviews
                      ? '(${Formatters.reviewCount(restroom.reviewCount)})'
                      : 'No reviews yet',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (restroom.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                restroom.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 16),
            PopIn(
              delay: const Duration(milliseconds: 90),
              dy: 10,
              child: FilledButton.icon(
                onPressed: onViewDetails,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('View details & reviews'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
