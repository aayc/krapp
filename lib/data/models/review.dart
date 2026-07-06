import '../../core/utils/parse.dart';

/// A single user review of a restroom.
///
/// Persisted at `/reviews/{restroomId}/{reviewId}`. Images live in Firebase
/// Storage; only their download URLs are stored here (see [imageUrls]).
class Review {
  const Review({
    required this.id,
    required this.restroomId,
    required this.rating,
    required this.text,
    required this.imageUrls,
    required this.authorId,
    required this.authorLabel,
    required this.createdAt,
  });

  /// RTDB push key. Empty for a not-yet-saved draft.
  final String id;
  final String restroomId;

  /// Star rating, constrained to 1–5 by the UI and security rules.
  final int rating;

  final String text;

  /// Firebase Storage download URLs for attached photos (may be empty).
  final List<String> imageUrls;

  final String authorId;

  /// Display name for the author. Anonymous auth has no name, so this defaults
  /// to "Anonymous"; kept as a field so a future profile feature can populate it.
  final String authorLabel;

  final int createdAt;

  bool get hasImages => imageUrls.isNotEmpty;

  /// Builds a review for submission. [id] and [imageUrls] are filled in by the
  /// repository once the push key is reserved and images are uploaded.
  factory Review.draft({
    required String restroomId,
    required int rating,
    required String text,
    required String authorId,
    String authorLabel = 'Anonymous',
  }) {
    return Review(
      id: '',
      restroomId: restroomId,
      rating: rating.clamp(1, 5),
      text: text.trim(),
      imageUrls: const [],
      authorId: authorId,
      authorLabel: authorLabel,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory Review.fromMap(String id, String restroomId, Object? raw) {
    final map = asMap(raw);
    return Review(
      id: id,
      restroomId: restroomId,
      rating: asInt(map['rating'], fallback: 0).clamp(0, 5),
      text: asString(map['text']),
      imageUrls: asStringList(map['imageUrls']),
      authorId: asString(map['authorId']),
      authorLabel: asString(map['authorLabel'], fallback: 'Anonymous'),
      createdAt: asInt(map['createdAt']),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'rating': rating,
      'text': text,
      'imageUrls': imageUrls,
      'authorId': authorId,
      'authorLabel': authorLabel,
      'createdAt': createdAt,
    };
  }

  Review copyWith({
    String? id,
    List<String>? imageUrls,
  }) {
    return Review(
      id: id ?? this.id,
      restroomId: restroomId,
      rating: rating,
      text: text,
      imageUrls: imageUrls ?? this.imageUrls,
      authorId: authorId,
      authorLabel: authorLabel,
      createdAt: createdAt,
    );
  }
}
