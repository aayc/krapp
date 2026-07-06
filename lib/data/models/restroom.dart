import '../../core/constants/restroom_taxonomy.dart';
import '../../core/utils/geohash.dart';
import '../../core/utils/parse.dart';

/// A restroom pin placed on the map by a user.
///
/// Persisted at `/restrooms/{id}` in Realtime Database. The class is immutable;
/// use [copyWith] to derive a modified instance.
///
/// Aggregate rating fields ([averageRating], [reviewCount]) are DENORMALISED:
/// they are maintained by [ReviewRepository] via an atomic transaction whenever
/// a review is added, so the map/list can show ratings without reading every
/// review. See docs/DATA_MODEL.md.
class Restroom {
  const Restroom({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.geohash,
    required this.category,
    required this.amenities,
    required this.description,
    required this.createdBy,
    required this.createdAt,
    required this.averageRating,
    required this.reviewCount,
  });

  /// RTDB push key. Empty only for a not-yet-saved draft.
  final String id;

  /// Short human label, e.g. "Blue Bottle on Mint St".
  final String name;

  final double latitude;
  final double longitude;

  /// Precomputed geohash of the coordinate (see [Geohash]).
  final String geohash;

  final RestroomCategory category;
  final Set<Amenity> amenities;
  final String description;

  /// UID of the anonymous account that created this pin.
  final String createdBy;

  /// Creation time in epoch milliseconds (UTC).
  final int createdAt;

  /// Denormalised aggregate rating (0 when there are no reviews yet).
  final double averageRating;
  final int reviewCount;

  bool get hasReviews => reviewCount > 0;

  /// Builds a brand-new restroom for submission. [id] is assigned by the
  /// repository from the RTDB push key, so it starts empty here.
  factory Restroom.draft({
    required String name,
    required double latitude,
    required double longitude,
    required RestroomCategory category,
    required Set<Amenity> amenities,
    required String description,
    required String createdBy,
  }) {
    return Restroom(
      id: '',
      name: name.trim(),
      latitude: latitude,
      longitude: longitude,
      geohash: Geohash.encode(latitude, longitude),
      category: category,
      amenities: amenities,
      description: description.trim(),
      createdBy: createdBy,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      averageRating: 0,
      reviewCount: 0,
    );
  }

  /// Deserialises from an RTDB snapshot value. [id] is the node key.
  factory Restroom.fromMap(String id, Object? raw) {
    final map = asMap(raw);
    return Restroom(
      id: id,
      name: asString(map['name']),
      latitude: asDouble(map['latitude']),
      longitude: asDouble(map['longitude']),
      geohash: asString(map['geohash']),
      category: RestroomCategory.fromName(asString(map['category'])),
      amenities: Amenity.setFromNames(asStringList(map['amenities'])),
      description: asString(map['description']),
      createdBy: asString(map['createdBy']),
      createdAt: asInt(map['createdAt']),
      averageRating: asDouble(map['averageRating']),
      reviewCount: asInt(map['reviewCount']),
    );
  }

  /// Serialises for writing to RTDB. Aggregate fields are written on create so
  /// security rules can validate their presence; they are later updated only
  /// through the aggregate transaction.
  Map<String, Object?> toMap() {
    return {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'geohash': geohash,
      'category': category.name,
      'amenities': amenities.map((a) => a.name).toList(),
      'description': description,
      'createdBy': createdBy,
      'createdAt': createdAt,
      'averageRating': averageRating,
      'reviewCount': reviewCount,
    };
  }

  Restroom copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    String? geohash,
    RestroomCategory? category,
    Set<Amenity>? amenities,
    String? description,
    String? createdBy,
    int? createdAt,
    double? averageRating,
    int? reviewCount,
  }) {
    return Restroom(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geohash: geohash ?? this.geohash,
      category: category ?? this.category,
      amenities: amenities ?? this.amenities,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      averageRating: averageRating ?? this.averageRating,
      reviewCount: reviewCount ?? this.reviewCount,
    );
  }
}
