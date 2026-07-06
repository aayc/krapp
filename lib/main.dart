import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'demo/demo_overrides.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';
import 'services/auth_service.dart';

/// Set at build/run time: `flutter run --dart-define=DEMO_MODE=true`.
/// In demo mode the app runs against seeded in-memory data with no Firebase —
/// ideal for local UI inspection and screenshots. See docs/TESTING.md.
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE');

/// App entry point.
///
/// Startup sequence (normal mode):
///  1. Load `.env` (Firebase config + Maps key live there).
///  2. Bail to a setup screen if credentials are still placeholders.
///  3. Initialise Firebase and enable RTDB offline persistence.
///  4. Ensure an anonymous user exists so every write has an owner UID.
///  5. Run the app inside a Riverpod [ProviderScope].
///
/// Any initialization failure is caught and surfaced on the setup screen rather
/// than crashing to a red error screen.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local profile storage (name + gender for reviews/theme) — needed in every
  // mode, including demo and the setup screen, so it's loaded first.
  final prefs = await SharedPreferences.getInstance();
  final prefsOverride = sharedPreferencesProvider.overrideWithValue(prefs);

  // Demo mode short-circuits everything: no .env, no Firebase, seeded data.
  if (kDemoMode) {
    runApp(
      ProviderScope(
        overrides: [...buildDemoOverrides(), prefsOverride],
        child: const KrappApp(),
      ),
    );
    return;
  }

  await _loadEnv();

  if (DefaultFirebaseOptions.isPlaceholder) {
    runApp(
      ProviderScope(
        overrides: [prefsOverride],
        child: const KrappApp(
          setupError:
              'Firebase values in .env are still TODO. Fill in the FIREBASE_* '
              'keys (see docs/SETUP.md), or run with --dart-define=DEMO_MODE=true.',
        ),
      ),
    );
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Offline cache: RTDB serves the last-known map/reviews without a network.
    FirebaseDatabase.instance.setPersistenceEnabled(true);

    await FirebaseAuthService(FirebaseAuth.instance).ensureSignedIn();

    runApp(
      ProviderScope(overrides: [prefsOverride], child: const KrappApp()),
    );
  } catch (error) {
    runApp(
      ProviderScope(
        overrides: [prefsOverride],
        child: KrappApp(setupError: error.toString()),
      ),
    );
  }
}

/// Loads `.env`. It's a bundled asset, but we tolerate its absence so the app
/// still boots (to the setup screen) on a fresh clone without a `.env`.
Future<void> _loadEnv() async {
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Missing/!unreadable .env -> treated as unconfigured downstream.
  }
}
