import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/restroom.dart';
import '../data/models/review.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/restroom_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/storage_repository.dart';
import '../services/auth_service.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';

/// Central dependency-injection graph for the app.
///
/// Everything flows from the three Firebase singletons at the top. Repositories
/// depend on those; UI-facing stream providers depend on repositories. Keeping
/// the wiring in one file makes the data flow easy to trace and trivial to
/// override in tests (swap a repository provider with a fake).

// ---------------------------------------------------------------------------
// Firebase singletons
// ---------------------------------------------------------------------------

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firebaseDatabaseProvider = Provider<FirebaseDatabase>(
  (ref) => FirebaseDatabase.instance,
);

final firebaseStorageProvider = Provider<FirebaseStorage>(
  (ref) => FirebaseStorage.instance,
);

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final authServiceProvider = Provider<AuthService>(
  (ref) => FirebaseAuthService(ref.watch(firebaseAuthProvider)),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => GeolocatorLocationService(),
);

/// Resolves typed addresses/places to coordinates for the search bar.
///
/// Prefers Google Places Text Search (handles arbitrary place names like
/// "Yellowstone", returns viewports to frame) using the Maps key from .env,
/// and falls back to the OS geocoder when the key is absent or the web API
/// is unreachable/not enabled.
final geocodingServiceProvider = Provider<GeocodingService>((ref) {
  final apiKey = dotenv.isInitialized
      ? dotenv.env['GOOGLE_MAPS_API_KEY']?.trim()
      : null;
  return ChainedGeocodingService([
    if (apiKey != null && apiKey.isNotEmpty && !apiKey.startsWith('TODO'))
      GooglePlacesService(apiKey: apiKey),
    PlatformGeocodingService(),
  ]);
});

/// Current signed-in UID (anonymous). Null until [AuthService.ensureSignedIn]
/// has completed in `main`.
final currentUidProvider = Provider<String?>(
  (ref) => ref.watch(authServiceProvider).uid,
);

// ---------------------------------------------------------------------------
// Local user profile
// ---------------------------------------------------------------------------

/// SharedPreferences singleton, loaded in `main()` before `runApp` and
/// provided via a ProviderScope override (the standard Riverpod pattern for
/// async singletons that must be ready at startup).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main()',
  ),
);

/// The local user profile (name + gender). `null` until onboarding completes,
/// which gates the map behind the profile screen and picks the theme flavor.
final profileProvider = NotifierProvider<ProfileController, UserProfile?>(
  ProfileController.new,
);

class ProfileController extends Notifier<UserProfile?> {
  static const _prefsKey = 'krapp.profile';

  @override
  UserProfile? build() {
    try {
      final prefs = ref.watch(sharedPreferencesProvider);
      return UserProfile.fromJson(prefs.getString(_prefsKey));
    } catch (_) {
      // Prefs not wired (e.g. bare widget tests): behave as "no profile yet".
      return null;
    }
  }

  Future<void> save(UserProfile profile) async {
    state = profile;
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setString(_prefsKey, profile.toJson());
    } catch (_) {
      // Persisting is best-effort; the in-memory profile still applies.
    }
  }
}

// ---------------------------------------------------------------------------
// Repositories
// ---------------------------------------------------------------------------

final storageRepositoryProvider = Provider<StorageRepository>(
  (ref) => FirebaseStorageRepository(ref.watch(firebaseStorageProvider)),
);

final restroomRepositoryProvider = Provider<RestroomRepository>(
  (ref) => FirebaseRestroomRepository(ref.watch(firebaseDatabaseProvider)),
);

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => FirebaseReviewRepository(
    ref.watch(firebaseDatabaseProvider),
    ref.watch(storageRepositoryProvider),
  ),
);

// ---------------------------------------------------------------------------
// Data streams (consumed by the UI)
// ---------------------------------------------------------------------------

/// All restrooms, live. Powers the map markers.
final restroomsProvider = StreamProvider<List<Restroom>>(
  (ref) => ref.watch(restroomRepositoryProvider).watchAll(),
);

/// A single restroom by id, live. Powers the detail screen header.
final restroomProvider = StreamProvider.family<Restroom?, String>(
  (ref, id) => ref.watch(restroomRepositoryProvider).watchById(id),
);

/// Reviews for a restroom, live, newest first.
final reviewsProvider = StreamProvider.family<List<Review>, String>(
  (ref, restroomId) =>
      ref.watch(reviewRepositoryProvider).watchForRestroom(restroomId),
);
