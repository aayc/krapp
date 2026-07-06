import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Firebase configuration, sourced from the repo-root `.env` at runtime.
///
/// Unlike the file `flutterfire configure` generates (which hardcodes values),
/// Krapp reads them from `.env` so all secrets live in one gitignored place.
/// Fill in the `FIREBASE_*` TODOs in `.env`; see docs/SETUP.md.
///
/// NOTE: `.env` must be loaded (via `dotenv.load()` in `main`) before these
/// getters are read.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => ios;

  static String _env(String key) => dotenv.env[key]?.trim() ?? '';

  /// True while any required Firebase value is missing or still a TODO. `main`
  /// uses this to show the setup screen instead of crashing on init.
  static bool get isPlaceholder {
    const required = [
      'FIREBASE_IOS_API_KEY',
      'FIREBASE_IOS_APP_ID',
      'FIREBASE_MESSAGING_SENDER_ID',
      'FIREBASE_PROJECT_ID',
      'FIREBASE_STORAGE_BUCKET',
      'FIREBASE_DATABASE_URL',
    ];
    return required.any((key) {
      final value = _env(key);
      return value.isEmpty || value.startsWith('TODO');
    });
  }

  static FirebaseOptions get ios {
    final bundleId = _env('FIREBASE_IOS_BUNDLE_ID');
    return FirebaseOptions(
      apiKey: _env('FIREBASE_IOS_API_KEY'),
      appId: _env('FIREBASE_IOS_APP_ID'),
      messagingSenderId: _env('FIREBASE_MESSAGING_SENDER_ID'),
      projectId: _env('FIREBASE_PROJECT_ID'),
      storageBucket: _env('FIREBASE_STORAGE_BUCKET'),
      databaseURL: _env('FIREBASE_DATABASE_URL'),
      iosBundleId: bundleId.isEmpty ? 'com.krapp.krapp' : bundleId,
    );
  }
}
