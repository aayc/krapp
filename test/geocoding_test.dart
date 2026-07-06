import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:krapp/services/geocoding_service.dart';

void main() {
  group('GooglePlacesService', () {
    http.Response okResponse() => http.Response(
          jsonEncode({
            'places': [
              {
                'displayName': {'text': 'Yellowstone National Park'},
                'formattedAddress': 'United States',
                'location': {'latitude': 44.428, 'longitude': -110.5885},
                'viewport': {
                  'low': {'latitude': 44.13, 'longitude': -111.15},
                  'high': {'latitude': 45.11, 'longitude': -109.83},
                },
              },
            ],
          }),
          200,
        );

    test('parses location, viewport, and label from an OK response', () async {
      late http.Request requested;
      final service = GooglePlacesService(
        apiKey: 'test-key',
        client: MockClient((request) async {
          requested = request;
          return okResponse();
        }),
      );

      final result = await service.search('Yellowstone');
      expect(result, isNotNull);
      expect(result!.location.latitude, closeTo(44.428, 0.001));
      expect(result.hasViewport, isTrue);
      expect(result.southwest!.longitude, closeTo(-111.15, 0.001));
      expect(result.label, 'Yellowstone National Park');

      expect(requested.headers['X-Goog-Api-Key'], 'test-key');
      expect(requested.headers['X-Goog-FieldMask'], contains('places.viewport'));
      final sent = jsonDecode(requested.body) as Map<String, dynamic>;
      expect(sent['textQuery'], 'Yellowstone');
      expect(sent.containsKey('locationBias'), isFalse);
    });

    test('biases towards the current view when near is given', () async {
      late http.Request requested;
      final service = GooglePlacesService(
        apiKey: 'k',
        client: MockClient((request) async {
          requested = request;
          return okResponse();
        }),
      );

      await service.search('Springfield', near: const LatLng(37.7, -122.4));
      final sent = jsonDecode(requested.body) as Map<String, dynamic>;
      final center = ((sent['locationBias']
          as Map<String, dynamic>)['circle'] as Map<String, dynamic>)['center'];
      expect((center as Map<String, dynamic>)['latitude'], closeTo(37.7, 0.001));
    });

    test('returns null on empty results, HTTP errors, and garbage', () async {
      Future<GeocodeResult?> searchWith(http.Response response) {
        final service = GooglePlacesService(
          apiKey: 'k',
          client: MockClient((_) async => response),
        );
        return service.search('nowhere');
      }

      expect(await searchWith(http.Response(jsonEncode({}), 200)), isNull);
      expect(
        await searchWith(http.Response(jsonEncode({'places': []}), 200)),
        isNull,
      );
      expect(await searchWith(http.Response('denied', 403)), isNull);
      expect(await searchWith(http.Response('not json', 200)), isNull);
    });
  });

  group('ChainedGeocodingService', () {
    test('falls through to the next service on a miss', () async {
      final chain = ChainedGeocodingService([
        _StubGeocoder(null),
        _StubGeocoder(const GeocodeResult(location: LatLng(1, 2))),
      ]);
      final result = await chain.search('anything');
      expect(result!.location.latitude, 1);
    });

    test('returns null when every service misses', () async {
      final chain = ChainedGeocodingService([
        _StubGeocoder(null),
        _StubGeocoder(null),
      ]);
      expect(await chain.search('anything'), isNull);
    });
  });

  group('DemoGeocodingService', () {
    final service = DemoGeocodingService();

    test('resolves known places and aliases (case-insensitive)', () async {
      final sf = await service.search('San Francisco');
      expect(sf, isNotNull);
      expect(sf!.location.latitude, closeTo(37.7749, 0.001));
      expect(sf.label, 'San Francisco, CA');

      final park = await service.search('Yellowstone');
      expect(park, isNotNull);
      expect(park!.location.latitude, closeTo(44.428, 0.001));
    });

    test('matches when the query contains a known place', () async {
      final result = await service.search('downtown seattle please');
      expect(result, isNotNull);
      expect(result!.location.latitude, closeTo(47.6062, 0.001));
    });

    test('returns null for empty or unknown queries', () async {
      expect(await service.search('   '), isNull);
      expect(await service.search('atlantis'), isNull);
    });
  });
}

class _StubGeocoder implements GeocodingService {
  _StubGeocoder(this.result);
  final GeocodeResult? result;

  @override
  Future<GeocodeResult?> search(String query, {LatLng? near}) async => result;
}
