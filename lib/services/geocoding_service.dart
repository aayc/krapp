import 'dart:convert';

import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:http/http.dart' as http;

/// A resolved place from a search query.
class GeocodeResult {
  const GeocodeResult({
    required this.location,
    this.southwest,
    this.northeast,
    this.label,
  });

  final LatLng location;

  /// Optional viewport corners. When present the map should fit this region
  /// instead of zooming to a fixed level — "Yellowstone" wants to frame the
  /// whole park, not zoom to a random meadow at street level.
  final LatLng? southwest;
  final LatLng? northeast;

  /// Human-readable resolved name (e.g. "Yellowstone National Park, USA"),
  /// used to confirm to the user what matched.
  final String? label;

  bool get hasViewport => southwest != null && northeast != null;
}

/// Turns a typed query — an address, a city, or an arbitrary place name like
/// "Yellowstone" — into map coordinates, so the map isn't dependent on the
/// device's GPS.
abstract interface class GeocodingService {
  /// Resolves [query] to a place, or `null` if nothing matched.
  /// [near] optionally biases results towards the current map view.
  Future<GeocodeResult?> search(String query, {LatLng? near});
}

/// Google Places **Text Search** — the same resolver Google Maps uses for the
/// search box, so truly free-form queries work: "Yellowstone", "Eiffel
/// Tower", "Ferry Building", a full address, whatever. Results carry a
/// viewport so the map can frame the whole place. Uses the existing Maps API
/// key — the key must have the **Places API (New)** enabled (see
/// docs/SETUP.md); when it isn't, this returns null and the chain falls back
/// to the OS geocoder.
///
/// (The classic Geocoding API was tried first but is address-oriented: it
/// returns ZERO_RESULTS for bare landmark names like "Yellowstone".)
class GooglePlacesService implements GeocodingService {
  GooglePlacesService({required this.apiKey, http.Client? client})
      : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  static const _endpoint = 'https://places.googleapis.com/v1/places:searchText';

  @override
  Future<GeocodeResult?> search(String query, {LatLng? near}) async {
    final q = query.trim();
    if (q.isEmpty) return null;

    final body = <String, Object?>{
      'textQuery': q,
      'pageSize': 1,
      // Soft bias (not a filter) towards the current view, like Google Maps:
      // "Springfield" near you beats one three states over.
      if (near != null)
        'locationBias': {
          'circle': {
            'center': {'latitude': near.latitude, 'longitude': near.longitude},
            'radius': 50000.0,
          },
        },
    };

    try {
      final response = await _client
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': apiKey,
              // Field mask keeps the response (and billing tier) minimal.
              'X-Goog-FieldMask':
                  'places.displayName,places.formattedAddress,'
                  'places.location,places.viewport',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final places = decoded['places'];
      if (places is! List || places.isEmpty) return null;

      final place = places.first as Map<String, dynamic>;
      final location = _latLng(place['location']);
      if (location == null) return null;

      final viewport = place['viewport'] as Map<String, dynamic>?;
      final displayName = place['displayName'] as Map<String, dynamic>?;
      return GeocodeResult(
        location: location,
        southwest: _latLng(viewport?['low']),
        northeast: _latLng(viewport?['high']),
        label: (displayName?['text'] as String?) ??
            place['formattedAddress'] as String?,
      );
    } catch (_) {
      // Offline, timeout, or a key without the Places API enabled — the
      // caller falls through to the next service in the chain.
      return null;
    }
  }

  LatLng? _latLng(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final lat = raw['latitude'];
    final lng = raw['longitude'];
    if (lat is! num || lng is! num) return null;
    return LatLng(lat.toDouble(), lng.toDouble());
  }
}

/// Uses the OS geocoder (CLGeocoder on iOS). Good with addresses and cities,
/// weaker on landmark names. Requires a network connection.
class PlatformGeocodingService implements GeocodingService {
  final _geocoding = Geocoding();

  @override
  Future<GeocodeResult?> search(String query, {LatLng? near}) async {
    final q = query.trim();
    if (q.isEmpty) return null;
    try {
      final results = await _geocoding.locationFromAddress(q);
      if (results.isEmpty) return null;
      final first = results.first;
      return GeocodeResult(location: LatLng(first.latitude, first.longitude));
    } catch (_) {
      // No match / offline / geocoder unavailable.
      return null;
    }
  }
}

/// Tries each service in order and returns the first hit. Lets the app prefer
/// Google's resolver but degrade gracefully to the platform geocoder when the
/// key is missing or the web API is unreachable.
class ChainedGeocodingService implements GeocodingService {
  const ChainedGeocodingService(this._services);

  final List<GeocodingService> _services;

  @override
  Future<GeocodeResult?> search(String query, {LatLng? near}) async {
    for (final service in _services) {
      final result = await service.search(query, near: near);
      if (result != null) return result;
    }
    return null;
  }
}

/// Offline stand-in for demo mode: matches a handful of well-known places so
/// the search bar works without a network. Unknown queries return `null`.
class DemoGeocodingService implements GeocodingService {
  static const Map<String, (LatLng, String)> _places = {
    'san francisco': (LatLng(37.7749, -122.4194), 'San Francisco, CA'),
    'sf': (LatLng(37.7749, -122.4194), 'San Francisco, CA'),
    'new york': (LatLng(40.7128, -74.0060), 'New York, NY'),
    'nyc': (LatLng(40.7128, -74.0060), 'New York, NY'),
    'los angeles': (LatLng(34.0522, -118.2437), 'Los Angeles, CA'),
    'la': (LatLng(34.0522, -118.2437), 'Los Angeles, CA'),
    'seattle': (LatLng(47.6062, -122.3321), 'Seattle, WA'),
    'chicago': (LatLng(41.8781, -87.6298), 'Chicago, IL'),
    'austin': (LatLng(30.2672, -97.7431), 'Austin, TX'),
    'london': (LatLng(51.5074, -0.1278), 'London, UK'),
    'paris': (LatLng(48.8566, 2.3522), 'Paris, France'),
    'tokyo': (LatLng(35.6762, 139.6503), 'Tokyo, Japan'),
    'yellowstone': (
      LatLng(44.4280, -110.5885),
      'Yellowstone National Park, WY'
    ),
  };

  @override
  Future<GeocodeResult?> search(String query, {LatLng? near}) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    final exact = _places[q];
    if (exact != null) {
      return GeocodeResult(location: exact.$1, label: exact.$2);
    }
    // Loose "contains" match for full names only (e.g. "downtown san
    // francisco"). Short aliases like "la"/"sf" are exact-match only, so they
    // don't spuriously match words like "atlantis".
    for (final entry in _places.entries) {
      if (entry.key.length >= 5 && q.contains(entry.key)) {
        return GeocodeResult(location: entry.value.$1, label: entry.value.$2);
      }
    }
    return null;
  }
}
