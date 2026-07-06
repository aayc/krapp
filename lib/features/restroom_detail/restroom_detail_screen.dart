import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/restroom_taxonomy.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/restroom.dart';
import '../../data/models/review.dart';
import '../../providers/providers.dart';
import '../add_review/add_review_screen.dart';
import '../common/async_views.dart';
import '../common/star_rating.dart';
import 'widgets/review_tile.dart';

/// Full detail for one restroom: attributes + all reviews, with an entry point
/// to write a new review.
class RestroomDetailScreen extends ConsumerWidget {
  const RestroomDetailScreen({super.key, required this.restroomId});

  final String restroomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restroomAsync = ref.watch(restroomProvider(restroomId));
    final reviewsAsync = ref.watch(reviewsProvider(restroomId));

    return Scaffold(
      appBar: AppBar(title: const Text('Restroom')),
      floatingActionButton: restroomAsync.value != null
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AddReviewScreen(restroomId: restroomId),
                ),
              ),
              icon: const Icon(Icons.rate_review_rounded),
              label: const Text('Write a review'),
            )
          : null,
      body: restroomAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(error: error),
        data: (restroom) {
          if (restroom == null) {
            return const EmptyView(
              icon: Icons.wc_rounded,
              title: 'This restroom no longer exists',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
            children: [
              _Header(restroom: restroom),
              const SizedBox(height: 20),
              if (restroom.amenities.isNotEmpty) ...[
                _AmenityWrap(amenities: restroom.amenities),
                const SizedBox(height: 20),
              ],
              if (restroom.description.isNotEmpty) ...[
                Text(
                  restroom.description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Reviews',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _ReviewsSection(reviewsAsync: reviewsAsync),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.restroom});
  final Restroom restroom;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                restroom.category.icon,
                color: scheme.onPrimaryContainer,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restroom.name.isEmpty
                        ? restroom.category.label
                        : restroom.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    restroom.category.label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              Formatters.rating(restroom.averageRating, restroom.reviewCount),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 10),
            StarRatingDisplay(rating: restroom.averageRating, size: 22),
            const SizedBox(width: 10),
            Text(
              restroom.hasReviews
                  ? Formatters.reviewCount(restroom.reviewCount)
                  : 'No reviews yet',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AmenityWrap extends StatelessWidget {
  const _AmenityWrap({required this.amenities});
  final Set<Amenity> amenities;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: amenities.map((amenity) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(amenity.icon, size: 16, color: scheme.onSecondaryContainer),
              const SizedBox(width: 6),
              Text(
                amenity.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  const _ReviewsSection({required this.reviewsAsync});
  final AsyncValue<List<Review>> reviewsAsync;

  @override
  Widget build(BuildContext context) {
    return reviewsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: LoadingView(),
      ),
      error: (error, _) => ErrorView(error: error),
      data: (reviews) {
        if (reviews.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: EmptyView(
              icon: Icons.reviews_outlined,
              title: 'Be the first to review',
              subtitle: 'Share cleanliness, access, and a photo to help others.',
            ),
          );
        }
        return Column(
          children: [
            for (final review in reviews) ...[
              ReviewTile(review: review),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
