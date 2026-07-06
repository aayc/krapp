import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
// `flutter_image_compress` re-exports `XFile` (from cross_file), so we don't
// need a separate image_picker import here just for the type.
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:uuid/uuid.dart';

/// Uploads review photos and returns their public URLs. The Firebase
/// implementation is the default; demo mode uses a no-op fake.
abstract interface class StorageRepository {
  Future<List<String>> uploadReviewImages({
    required String restroomId,
    required String reviewId,
    required List<XFile> images,
  });
}

/// Firebase Storage implementation.
///
/// Storage layout mirrors the database: `review_images/{restroomId}/{reviewId}/{uuid}.jpg`.
/// This keeps a review's images grouped and easy to clean up, and lets security
/// rules scope writes per restroom/review.
class FirebaseStorageRepository implements StorageRepository {
  FirebaseStorageRepository(this._storage);

  final FirebaseStorage _storage;
  static const _uuid = Uuid();

  /// Client-side compression budget. Review photos don't need to be full-res;
  /// this keeps uploads fast and storage/bandwidth cheap (free-tier friendly).
  static const int _maxDimension = 1600;
  static const int _jpegQuality = 70;

  /// Compresses and uploads [images], returning their download URLs in order.
  /// Images that fail to compress are skipped rather than failing the review.
  @override
  Future<List<String>> uploadReviewImages({
    required String restroomId,
    required String reviewId,
    required List<XFile> images,
  }) async {
    final urls = <String>[];
    for (final image in images) {
      final bytes = await _compress(image);
      if (bytes == null) continue;

      final ref = _storage.ref(
        'review_images/$restroomId/$reviewId/${_uuid.v4()}.jpg',
      );
      await ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      urls.add(await ref.getDownloadURL());
    }
    return urls;
  }

  Future<Uint8List?> _compress(XFile image) async {
    return FlutterImageCompress.compressWithFile(
      image.path,
      minWidth: _maxDimension,
      minHeight: _maxDimension,
      quality: _jpegQuality,
      format: CompressFormat.jpeg,
    );
  }
}
