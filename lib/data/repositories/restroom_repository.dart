import 'package:firebase_database/firebase_database.dart';

import '../models/restroom.dart';
import '../../core/utils/parse.dart';

/// Read/write access to restrooms. The app depends on this interface; the
/// Firebase implementation is the default, and an in-memory implementation
/// backs demo mode (see data/repositories/in_memory/).
abstract interface class RestroomRepository {
  /// Streams every restroom, newest first. Powers the map markers.
  Stream<List<Restroom>> watchAll();

  /// Streams a single restroom (detail screen), or `null` if removed.
  Stream<Restroom?> watchById(String id);

  /// Persists a new restroom and returns its generated id.
  Future<String> create(Restroom draft);
}

/// Realtime Database implementation, reading/writing the `/restrooms` node.
class FirebaseRestroomRepository implements RestroomRepository {
  FirebaseRestroomRepository(this._db);

  final FirebaseDatabase _db;

  DatabaseReference get _ref => _db.ref('restrooms');

  /// NOTE (scaling): loads the full collection. Right for an MVP with
  /// client-side clustering (docs/DECISIONS.md, ADR-0004). Swap to a
  /// geohash-bounded query here when the dataset grows — no model changes,
  /// since [Restroom.geohash] is already persisted.
  @override
  Stream<List<Restroom>> watchAll() {
    return _ref.onValue.map((event) {
      final value = event.snapshot.value;
      if (value == null) return <Restroom>[];

      final map = asMap(value);
      final restrooms =
          map.entries
              .map((entry) => Restroom.fromMap(entry.key, entry.value))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return restrooms;
    });
  }

  @override
  Stream<Restroom?> watchById(String id) {
    return _ref.child(id).onValue.map((event) {
      final value = event.snapshot.value;
      if (value == null) return null;
      return Restroom.fromMap(id, value);
    });
  }

  @override
  Future<String> create(Restroom draft) async {
    final ref = _ref.push();
    final id = ref.key!;
    await ref.set(draft.copyWith(id: id).toMap());
    return id;
  }
}
