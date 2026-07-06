import 'dart:async';

import 'package:image_picker/image_picker.dart';

import '../data/models/restroom.dart';
import '../data/models/review.dart';
import '../data/repositories/restroom_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/storage_repository.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import 'demo_data.dart';

/// Reactive in-memory backing store for demo mode.
///
/// Behaves like the Firebase layer (live streams, denormalised aggregate,
/// append-only reviews) but holds everything in memory, so the whole app is
/// runnable/inspectable with no network or credentials. Adding a restroom or
/// review updates the relevant streams immediately.
class InMemoryStore {
  InMemoryStore({
    required List<Restroom> restrooms,
    required Map<String, List<Review>> reviews,
  })  : _restrooms = [...restrooms],
        _reviews = {
          for (final entry in reviews.entries) entry.key: [...entry.value],
        };

  /// Builds a store pre-populated with [DemoSeed] sample data.
  factory InMemoryStore.seeded() {
    final (restrooms, reviews) = DemoSeed.build();
    return InMemoryStore(restrooms: restrooms, reviews: reviews);
  }

  final List<Restroom> _restrooms;
  final Map<String, List<Review>> _reviews;

  final StreamController<List<Restroom>> _restroomsCtrl =
      StreamController<List<Restroom>>.broadcast();
  final Map<String, StreamController<List<Review>>> _reviewCtrls = {};

  int _seq = 0;
  String _nextId(String prefix) =>
      '$prefix-${DateTime.now().millisecondsSinceEpoch}-${_seq++}';

  List<Restroom> _sortedRestrooms() =>
      [..._restrooms]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Review> _sortedReviews(String restroomId) =>
      [...?_reviews[restroomId]]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Restroom? _find(String id) {
    for (final r in _restrooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  StreamController<List<Review>> _ctrlFor(String restroomId) =>
      _reviewCtrls.putIfAbsent(
        restroomId,
        () => StreamController<List<Review>>.broadcast(),
      );

  // Streams replay current state on subscribe (so late subscribers, e.g. the
  // detail screen, see data immediately), then push updates.
  Stream<List<Restroom>> watchRestrooms() async* {
    yield _sortedRestrooms();
    yield* _restroomsCtrl.stream;
  }

  Stream<Restroom?> watchRestroom(String id) async* {
    yield _find(id);
    yield* _restroomsCtrl.stream.map((_) => _find(id));
  }

  Stream<List<Review>> watchReviews(String restroomId) async* {
    yield _sortedReviews(restroomId);
    yield* _ctrlFor(restroomId).stream;
  }

  Future<String> createRestroom(Restroom draft) async {
    final id = _nextId('demo-restroom');
    _restrooms.add(draft.copyWith(id: id));
    _restroomsCtrl.add(_sortedRestrooms());
    return id;
  }

  Future<Review> addReview(Review draft) async {
    final id = _nextId('demo-review');
    final review = draft.copyWith(id: id);
    (_reviews[draft.restroomId] ??= <Review>[]).add(review);
    _ctrlFor(draft.restroomId).add(_sortedReviews(draft.restroomId));
    _foldRatingIntoAggregate(draft.restroomId, review.rating);
    return review;
  }

  void _foldRatingIntoAggregate(String restroomId, int rating) {
    final index = _restrooms.indexWhere((r) => r.id == restroomId);
    if (index == -1) return;
    final current = _restrooms[index];
    final newCount = current.reviewCount + 1;
    final newAvg =
        ((current.averageRating * current.reviewCount) + rating) / newCount;
    _restrooms[index] = current.copyWith(
      reviewCount: newCount,
      averageRating: double.parse(newAvg.toStringAsFixed(3)),
    );
    _restroomsCtrl.add(_sortedRestrooms());
  }
}

/// In-memory [RestroomRepository] backed by an [InMemoryStore].
class InMemoryRestroomRepository implements RestroomRepository {
  InMemoryRestroomRepository(this._store);
  final InMemoryStore _store;

  @override
  Stream<List<Restroom>> watchAll() => _store.watchRestrooms();

  @override
  Stream<Restroom?> watchById(String id) => _store.watchRestroom(id);

  @override
  Future<String> create(Restroom draft) => _store.createRestroom(draft);
}

/// In-memory [ReviewRepository]. Photos aren't uploaded in demo mode.
class InMemoryReviewRepository implements ReviewRepository {
  InMemoryReviewRepository(this._store);
  final InMemoryStore _store;

  @override
  Stream<List<Review>> watchForRestroom(String restroomId) =>
      _store.watchReviews(restroomId);

  @override
  Future<Review> addReview({
    required Review draft,
    required List<XFile> images,
  }) {
    return _store.addReview(draft);
  }
}

/// No-op storage for demo mode — returns no URLs.
class InMemoryStorageRepository implements StorageRepository {
  @override
  Future<List<String>> uploadReviewImages({
    required String restroomId,
    required String reviewId,
    required List<XFile> images,
  }) async {
    return const <String>[];
  }
}

/// Fake auth that returns a fixed demo UID without touching Firebase.
class DemoAuthService implements AuthService {
  @override
  String? get uid => 'demo-user';

  @override
  Future<String> ensureSignedIn() async => 'demo-user';
}

/// No-prompt location for demo mode: reports no fix (not denied), so the map
/// simply stays on the default SF camera where the seeded pins are, and iOS
/// never shows a location permission dialog.
class DemoLocationService implements LocationService {
  @override
  Future<LocationResult> getCurrentPosition() async =>
      const LocationResult(position: null, denied: false);
}
