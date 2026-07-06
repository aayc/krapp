// `Override` (the type of a provider override) is exported from misc.dart, not
// the main barrel, in Riverpod 3.
import 'package:flutter_riverpod/misc.dart' show Override;

import '../providers/providers.dart';
import '../services/geocoding_service.dart';
import 'in_memory_store.dart';

/// Riverpod overrides that swap the Firebase-backed repositories/services for
/// in-memory demo implementations. Because the UI-facing stream providers
/// (`restroomsProvider`, etc.) derive from these repository providers, this is
/// the only wiring needed — the `firebase_*` providers are never read in demo
/// mode, so Firebase is never initialised.
List<Override> buildDemoOverrides() {
  final store = InMemoryStore.seeded();
  return [
    restroomRepositoryProvider.overrideWithValue(
      InMemoryRestroomRepository(store),
    ),
    reviewRepositoryProvider.overrideWithValue(
      InMemoryReviewRepository(store),
    ),
    storageRepositoryProvider.overrideWithValue(
      InMemoryStorageRepository(),
    ),
    authServiceProvider.overrideWithValue(DemoAuthService()),
    locationServiceProvider.overrideWithValue(DemoLocationService()),
    geocodingServiceProvider.overrideWithValue(DemoGeocodingService()),
  ];
}
