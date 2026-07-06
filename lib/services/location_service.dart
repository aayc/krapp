import 'package:geolocator/geolocator.dart';

/// Result of a location request, distinguishing "denied" from "worked" so the
/// UI can decide whether to nudge the user toward Settings.
class LocationResult {
  const LocationResult({required this.position, required this.denied});

  final Position? position;
  final bool denied;

  bool get hasPosition => position != null;
}

/// Provides the device location. The geolocator implementation is the default;
/// demo mode uses a no-op implementation that never prompts.
abstract interface class LocationService {
  /// A sensible default camera target used before we have a real fix (downtown
  /// San Francisco). Keeps the first frame from showing the middle of the ocean.
  static const double defaultLat = 37.7749;
  static const double defaultLng = -122.4194;

  /// Requests permission if needed and returns the current position.
  /// Never throws for common denial paths — inspect [LocationResult.denied].
  Future<LocationResult> getCurrentPosition();
}

/// Real implementation backed by `geolocator`.
class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationResult> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationResult(position: null, denied: true);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return const LocationResult(position: null, denied: true);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return LocationResult(position: position, denied: false);
    } catch (_) {
      // Timeout or transient failure — fall back to last known if available.
      final last = await Geolocator.getLastKnownPosition();
      return LocationResult(position: last, denied: false);
    }
  }
}
