/// Safe coercion helpers for data coming out of Firebase Realtime Database.
///
/// RTDB returns loosely-typed values: a node is delivered as
/// `Map<Object?, Object?>`, numbers may arrive as `int` or `double`, and any
/// field can be missing (`null`). These helpers centralise the defensive
/// parsing so model `fromMap` constructors stay readable and never throw on
/// unexpected/legacy data shapes.
library;

/// Converts an RTDB node value into a `Map<String, dynamic>`.
///
/// RTDB hands us `Map<Object?, Object?>`; this normalises the keys to `String`
/// so the rest of the codebase can use ordinary map access.
Map<String, dynamic> asMap(Object? value) {
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return <String, dynamic>{};
}

String asString(Object? value, {String fallback = ''}) {
  if (value is String) return value;
  if (value == null) return fallback;
  return value.toString();
}

double asDouble(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool asBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

/// Parses a list of strings from an RTDB value that may be stored either as a
/// JSON array (`List`) or as a keyed map (`{ "0": "a", "1": "b" }`).
List<String> asStringList(Object? value) {
  if (value is List) {
    return value.whereType<Object?>().map((e) => e.toString()).toList();
  }
  if (value is Map) {
    return value.values.map((e) => e.toString()).toList();
  }
  return <String>[];
}
