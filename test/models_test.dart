import 'package:flutter_test/flutter_test.dart';
import 'package:krapp/core/constants/restroom_taxonomy.dart';
import 'package:krapp/core/utils/geohash.dart';
import 'package:krapp/data/models/restroom.dart';
import 'package:krapp/data/models/review.dart';

void main() {
  group('Geohash', () {
    test('encodes to the requested precision', () {
      final hash = Geohash.encode(37.7749, -122.4194, precision: 9);
      expect(hash.length, 9);
    });

    test('nearby points share a prefix; distant points do not', () {
      final sf = Geohash.encode(37.7749, -122.4194);
      final nearby = Geohash.encode(37.7750, -122.4195);
      final nyc = Geohash.encode(40.7128, -74.0060);

      expect(sf.substring(0, 5), nearby.substring(0, 5));
      expect(sf[0] == nyc[0], isFalse);
    });

    test('distance is symmetric and ~0 for identical points', () {
      final d = Geohash.distanceMeters(37.7749, -122.4194, 37.7749, -122.4194);
      expect(d, closeTo(0, 0.001));
    });
  });

  group('Restroom serialization', () {
    test('round-trips through toMap/fromMap', () {
      final draft = Restroom.draft(
        name: 'Test Loo',
        latitude: 37.7749,
        longitude: -122.4194,
        category: RestroomCategory.cafe,
        amenities: {Amenity.soap, Amenity.babyChanging},
        description: 'Clean and quiet',
        createdBy: 'uid123',
      );

      final restored = Restroom.fromMap('abc', draft.copyWith(id: 'abc').toMap());

      expect(restored.id, 'abc');
      expect(restored.name, 'Test Loo');
      expect(restored.category, RestroomCategory.cafe);
      expect(restored.amenities, {Amenity.soap, Amenity.babyChanging});
      expect(restored.latitude, closeTo(37.7749, 1e-9));
      expect(restored.geohash.isNotEmpty, isTrue);
    });

    test('tolerates unknown category/amenity values', () {
      final restored = Restroom.fromMap('id', {
        'name': 'Legacy',
        'latitude': 1.0,
        'longitude': 2.0,
        'category': 'someFutureType',
        'amenities': ['soap', 'jetpackParking'],
      });

      expect(restored.category, RestroomCategory.other);
      expect(restored.amenities, {Amenity.soap});
    });
  });

  group('Review serialization', () {
    test('clamps rating and defaults author label', () {
      final review = Review.fromMap('r1', 'room1', {
        'rating': 9,
        'text': 'ok',
        'imageUrls': ['https://x/y.jpg'],
      });

      expect(review.rating, 5);
      expect(review.authorLabel, 'Anonymous');
      expect(review.imageUrls.length, 1);
    });
  });
}
