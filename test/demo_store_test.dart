import 'package:flutter_test/flutter_test.dart';
import 'package:krapp/data/models/restroom.dart';
import 'package:krapp/data/models/review.dart';
import 'package:krapp/core/constants/restroom_taxonomy.dart';
import 'package:krapp/demo/demo_data.dart';
import 'package:krapp/demo/in_memory_store.dart';

void main() {
  group('DemoSeed', () {
    test('seeds restrooms with aggregates consistent with their reviews', () {
      final (restrooms, reviews) = DemoSeed.build();
      expect(restrooms, isNotEmpty);

      for (final r in restrooms) {
        final revs = reviews[r.id] ?? const <Review>[];
        expect(r.reviewCount, revs.length,
            reason: 'reviewCount should match seeded reviews for ${r.id}');
        if (revs.isNotEmpty) {
          final avg = revs.map((e) => e.rating).reduce((a, b) => a + b) / revs.length;
          expect(r.averageRating, closeTo(avg, 0.01));
        }
      }
    });
  });

  group('InMemoryStore', () {
    test('watchRestrooms replays current state on subscribe', () async {
      final store = InMemoryStore.seeded();
      final first = await store.watchRestrooms().first;
      expect(first, isNotEmpty);
    });

    test('adding a review updates the restroom aggregate and streams', () async {
      final store = InMemoryStore(
        restrooms: [
          Restroom.draft(
            name: 'Test',
            latitude: 1,
            longitude: 2,
            category: RestroomCategory.other,
            amenities: const {},
            description: '',
            createdBy: 'demo-user',
          ).copyWith(id: 'x'),
        ],
        reviews: const {},
      );

      final review = await store.addReview(
        Review.draft(
          restroomId: 'x',
          rating: 4,
          text: 'ok',
          authorId: 'demo-user',
        ),
      );
      expect(review.id, isNotEmpty);

      final restroom = await store.watchRestroom('x').first;
      expect(restroom!.reviewCount, 1);
      expect(restroom.averageRating, 4.0);

      final reviews = await store.watchReviews('x').first;
      expect(reviews.length, 1);
    });
  });
}
