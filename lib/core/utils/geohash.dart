import 'dart:math' as math;

/// Minimal geohash encoder.
///
/// A geohash encodes a `(lat, lng)` pair into a short base-32 string where a
/// shared prefix implies spatial proximity. We persist a geohash alongside each
/// restroom so the data layer can later support efficient viewport queries in
/// Realtime Database (RTDB has no native geo query — you range-scan on a sorted
/// geohash index instead).
///
/// The current app streams all restrooms and clusters them client-side (see
/// docs/DECISIONS.md, ADR-0004). The geohash is stored now so switching to
/// bounded queries later is a data-layer change only, with no migration.
class Geohash {
  Geohash._();

  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  /// Encodes [latitude]/[longitude] into a geohash of [precision] characters.
  /// Precision 9 (~4.8m) is plenty for a single restroom pin.
  static String encode(
    double latitude,
    double longitude, {
    int precision = 9,
  }) {
    var latInterval = [-90.0, 90.0];
    var lngInterval = [-180.0, 180.0];

    final geohash = StringBuffer();
    var isEven = true;
    var bit = 0;
    var currentChar = 0;

    while (geohash.length < precision) {
      double mid;
      if (isEven) {
        mid = (lngInterval[0] + lngInterval[1]) / 2;
        if (longitude > mid) {
          currentChar = (currentChar << 1) + 1;
          lngInterval[0] = mid;
        } else {
          currentChar = currentChar << 1;
          lngInterval[1] = mid;
        }
      } else {
        mid = (latInterval[0] + latInterval[1]) / 2;
        if (latitude > mid) {
          currentChar = (currentChar << 1) + 1;
          latInterval[0] = mid;
        } else {
          currentChar = currentChar << 1;
          latInterval[1] = mid;
        }
      }

      isEven = !isEven;
      if (bit < 4) {
        bit++;
      } else {
        geohash.write(_base32[currentChar]);
        bit = 0;
        currentChar = 0;
      }
    }

    return geohash.toString();
  }

  /// Great-circle distance in meters between two coordinates (Haversine).
  /// Used for "distance from me" labels in the UI.
  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
}
