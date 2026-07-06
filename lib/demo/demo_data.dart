import '../core/constants/restroom_taxonomy.dart';
import '../core/utils/geohash.dart';
import '../data/models/restroom.dart';
import '../data/models/review.dart';

/// Sample data for demo mode. Placed around downtown San Francisco (the default
/// map center) so the map has visible pins without any backend. Aggregates
/// (averageRating/reviewCount) are computed from the seeded reviews so the demo
/// stays self-consistent.
class DemoSeed {
  DemoSeed._();

  static const double _lat = 37.7749;
  static const double _lng = -122.4194;
  static const String _uid = 'demo-user';

  static (List<Restroom>, Map<String, List<Review>>) build() {
    final now = DateTime.now().millisecondsSinceEpoch;
    int daysAgo(int d) => now - d * 86400000;

    Review rev(
      String restroomId,
      String id,
      int rating,
      String text, {
      List<String> images = const [],
      String who = 'Anonymous',
      int age = 3,
    }) {
      return Review(
        id: id,
        restroomId: restroomId,
        rating: rating,
        text: text,
        imageUrls: images,
        authorId: _uid,
        authorLabel: who,
        createdAt: daysAgo(age),
      );
    }

    final reviews = <String, List<Review>>{
      'demo-1': [
        rev('demo-1', 'r1', 5, 'Spotless and surprisingly quiet. Attendant keeps it immaculate.',
            images: ['https://picsum.photos/seed/krapp1/600/400'], who: 'Jordan', age: 1),
        rev('demo-1', 'r2', 4, 'Clean and well stocked, gets a little busy around lunch.',
            who: 'Sam', age: 6),
      ],
      'demo-2': [
        rev('demo-2', 'r3', 2, 'Out of paper towels and the lock was broken. Meh.',
            who: 'Alex', age: 2),
        rev('demo-2', 'r4', 3, 'Fine in a pinch. Ask the barista for the code.',
            images: ['https://picsum.photos/seed/krapp2/600/400'], who: 'Riley', age: 9),
      ],
      'demo-3': [
        rev('demo-3', 'r5', 5, 'Big accessible stall, baby changing table, and it smelled clean!',
            images: ['https://picsum.photos/seed/krapp3/600/400', 'https://picsum.photos/seed/krapp3b/600/400'],
            who: 'Casey', age: 3),
      ],
      'demo-5': [
        rev('demo-5', 'r6', 4, 'Park restroom but honestly better than most cafes downtown.',
            who: 'Morgan', age: 4),
        rev('demo-5', 'r7', 4, 'Free, open early, decent shape.', who: 'Taylor', age: 12),
      ],
    };

    Restroom room(
      String id,
      String name,
      double dLat,
      double dLng,
      RestroomCategory category,
      Set<Amenity> amenities,
      String description,
      int age,
    ) {
      final revs = reviews[id] ?? const <Review>[];
      final count = revs.length;
      final avg = count == 0
          ? 0.0
          : revs.map((r) => r.rating).reduce((a, b) => a + b) / count;
      final lat = _lat + dLat;
      final lng = _lng + dLng;
      return Restroom(
        id: id,
        name: name,
        latitude: lat,
        longitude: lng,
        geohash: Geohash.encode(lat, lng),
        category: category,
        amenities: amenities,
        description: description,
        createdBy: _uid,
        createdAt: daysAgo(age),
        averageRating: double.parse(avg.toStringAsFixed(2)),
        reviewCount: count,
      );
    }

    final restrooms = <Restroom>[
      room('demo-1', 'Ferry Building Marketplace', 0.0016, 0.0125,
          RestroomCategory.mall,
          {Amenity.wheelchairAccessible, Amenity.babyChanging, Amenity.soap, Amenity.freeToUse},
          'Ground floor near the back stalls. Usually the cleanest option nearby.', 2),
      room('demo-2', 'Corner Cafe (customers only)', 0.0009, -0.0031,
          RestroomCategory.cafe,
          {Amenity.requiresKey, Amenity.toiletPaper},
          'Single stall in the back. Staff will give you the door code.', 5),
      room('demo-3', 'Public Library — 1st floor', -0.0011, 0.0008,
          RestroomCategory.publicRestroom,
          {Amenity.wheelchairAccessible, Amenity.babyChanging, Amenity.genderNeutral, Amenity.soap, Amenity.freeToUse, Amenity.menstrualProducts},
          'Spacious, accessible, and well maintained. Gender-neutral option available.', 3),
      room('demo-4', 'Shell Station', 0.0026, -0.0045,
          RestroomCategory.gasStation,
          {Amenity.requiresKey},
          'Key at the register. Rough but available 24/7.', 8),
      room('demo-5', 'Yerba Buena Gardens', -0.0027, 0.0036,
          RestroomCategory.park,
          {Amenity.freeToUse, Amenity.wheelchairAccessible, Amenity.handDryer},
          'Restroom by the fountain. Open dawn to dusk.', 4),
      room('demo-6', 'Hotel Lobby (ask nicely)', 0.0004, 0.0061,
          RestroomCategory.hotel,
          {Amenity.soap, Amenity.paperTowels, Amenity.freeToUse},
          'Lobby restroom past the elevators. Nobody checks.', 15),
      room('demo-7', 'Transit Center — Level 2', 0.0019, 0.0072,
          RestroomCategory.transitStation,
          {Amenity.wheelchairAccessible, Amenity.freeToUse, Amenity.handDryer},
          'Near the bus deck. Busy but regularly cleaned.', 7),
    ];

    return (restrooms, reviews);
  }
}
