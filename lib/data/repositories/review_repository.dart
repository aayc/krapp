import 'package:firebase_database/firebase_database.dart';
import 'package:image_picker/image_picker.dart';

import '../models/review.dart';
import '../../core/utils/parse.dart';
import 'storage_repository.dart';

/// Read/write access to reviews. The Firebase implementation also maintains the
/// denormalised rating aggregate on the parent restroom; the demo fake mirrors
/// that behaviour in memory.
abstract interface class ReviewRepository {
  /// Streams reviews for a restroom, newest first.
  Stream<List<Review>> watchForRestroom(String restroomId);

  /// Submits a review (uploading [images]) and returns the stored record.
  Future<Review> addReview({
    required Review draft,
    required List<XFile> images,
  });
}

/// Realtime Database implementation over `/reviews/{restroomId}`.
class FirebaseReviewRepository implements ReviewRepository {
  FirebaseReviewRepository(this._db, this._storage);

  final FirebaseDatabase _db;
  final StorageRepository _storage;

  DatabaseReference _reviewsRef(String restroomId) =>
      _db.ref('reviews/$restroomId');

  @override
  Stream<List<Review>> watchForRestroom(String restroomId) {
    return _reviewsRef(restroomId).onValue.map((event) {
      final value = event.snapshot.value;
      if (value == null) return <Review>[];

      final map = asMap(value);
      final reviews =
          map.entries
              .map((e) => Review.fromMap(e.key, restroomId, e.value))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reviews;
    });
  }

  /// Ordering matters: images upload under the reserved [reviewId] BEFORE the
  /// review record is written, so a review record never references a missing
  /// image. The aggregate update runs last and is transactional, so concurrent
  /// reviews can't clobber each other's counts.
  @override
  Future<Review> addReview({
    required Review draft,
    required List<XFile> images,
  }) async {
    final ref = _reviewsRef(draft.restroomId).push();
    final reviewId = ref.key!;

    final urls = await _storage.uploadReviewImages(
      restroomId: draft.restroomId,
      reviewId: reviewId,
      images: images,
    );

    final review = draft.copyWith(id: reviewId, imageUrls: urls);
    await ref.set(review.toMap());
    await _foldRatingIntoAggregate(draft.restroomId, review.rating);
    return review;
  }

  /// Incrementally updates `averageRating`/`reviewCount` on the restroom using a
  /// transaction so it stays correct under concurrent writes. O(1) — it never
  /// re-reads the full review list.
  Future<void> _foldRatingIntoAggregate(String restroomId, int rating) async {
    final restroomRef = _db.ref('restrooms/$restroomId');
    await restroomRef.runTransaction((currentData) {
      if (currentData == null) return Transaction.abort();

      final map = Map<String, Object?>.from(asMap(currentData));
      final count = asInt(map['reviewCount']);
      final avg = asDouble(map['averageRating']);

      final newCount = count + 1;
      final newAvg = ((avg * count) + rating) / newCount;

      map['reviewCount'] = newCount;
      map['averageRating'] = double.parse(newAvg.toStringAsFixed(3));
      return Transaction.success(map);
    });
  }
}
