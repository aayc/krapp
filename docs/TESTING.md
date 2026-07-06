# Testing & local inspection

Ways to run, look at, and verify Krapp locally — from a zero-backend UI preview
to full on-device runs.

## TL;DR

```bash
# See the whole app with sample data, no Firebase/credentials needed:
./tool/run_demo.sh                 # hot-reload dev session on a simulator

# Or build + install + launch non-interactively, then screenshot it:
./tool/run_demo.sh --install
./tool/screenshot.sh map.png       # saved to build/screenshots/

# Fast checks:
flutter analyze                    # 0 issues expected
flutter test                       # unit + widget + demo-store tests
```

## Demo mode (inspect the UI with no backend)

Demo mode runs the entire app against **seeded in-memory data** with **no
Firebase** and **no credentials**. It's the fastest way to look at and click
through the real UI (map, add-restroom, detail, reviews).

Enable it with a dart-define:

```bash
flutter run --dart-define=DEMO_MODE=true
```

What it does (see `lib/main.dart`):

- Skips `.env` loading and Firebase init entirely.
- Wraps the app in a `ProviderScope` with `buildDemoOverrides()`
  (`lib/demo/demo_overrides.dart`), which swaps the Firebase-backed
  repositories/services for in-memory fakes:
  - `InMemoryRestroomRepository` / `InMemoryReviewRepository` — reactive stores
    that behave like RTDB (live streams, denormalised rating aggregate,
    append-only reviews). See `lib/demo/in_memory_store.dart`.
  - `InMemoryStorageRepository` — no-op photo upload.
  - `DemoAuthService` — fixed `demo-user` UID, no Firebase Auth.
  - `DemoLocationService` — reports no fix without prompting, so the map stays
    on the seeded San Francisco pins and iOS doesn't pop a location dialog.
- Seeds ~7 restrooms and several reviews around downtown SF
  (`lib/demo/demo_data.dart`), with aggregates computed to stay self-consistent.

Because demo mode still uses the real `GoogleMap` widget, the **map tiles need a
valid `GOOGLE_MAPS_API_KEY`** in `.env` (run `./tool/gen_ios_secrets.sh` once).
Without it the UI works but tiles are grey.

Adding a restroom or review in demo mode updates the in-memory streams live, so
you can exercise the full create/review flows and watch ratings roll up.

## Running on the iOS Simulator + screenshots

`./tool/run_demo.sh --install` boots a simulator (default **iPhone 16 Pro**;
override with `SIM_NAME`), builds, installs, and launches the app. Then capture
what's on screen:

```bash
./tool/screenshot.sh                 # timestamped png in build/screenshots/
./tool/screenshot.sh detail.png      # custom name
```

Under the hood these use the standard simulator tooling:

```bash
xcrun simctl boot "iPhone 16 Pro"
xcrun simctl install booted build/ios/iphonesimulator/Runner.app
xcrun simctl launch booted com.krapp.krapp
xcrun simctl io booted screenshot out.png
```

Notes:
- A fresh install shows the **profile onboarding** screen first (name +
  gender). To skip it in automation, seed the profile straight into the app's
  sandboxed NSUserDefaults, then (re)launch:

```bash
CONTAINER=$(xcrun simctl get_app_container booted com.krapp.krapp data)
xcrun simctl spawn booted defaults import \
  "$CONTAINER/Library/Preferences/com.krapp.krapp" profile-seed.plist
```

  where `profile-seed.plist` sets the key `flutter.krapp.profile` to a JSON
  string like `{"firstName":"Aaron","lastInitial":"C","gender":"male"}`
  (gender is one of `male` / `female` / `nonbinary` and picks the theme).
  Importing into the plain `com.krapp.krapp` domain does **not** work — that
  writes simulator-level defaults the sandboxed app never reads.
- The first launch of a build may show grey tiles for a second while the map
  loads; wait a beat before screenshotting.
- iOS may show a one-time location permission dialog in **normal** mode; demo
  mode avoids it.
- If overlays ever fail to composite over the map after many rapid reinstalls,
  restart the simulator (`xcrun simctl shutdown all` then boot) — it's a
  Simulator rendering hiccup, not an app bug.

## Hot-reload dev loop

For iterating on UI, run interactively and press `r` (hot reload) / `R` (hot
restart):

```bash
./tool/run_demo.sh                 # = flutter run --dart-define=DEMO_MODE=true
```

## Automated tests

```bash
flutter test
```

Current suites (no Firebase required):

- `test/models_test.dart` — geohash encoding/distance, Restroom/Review
  serialization round-trips, tolerance to unknown enum values, rating clamping.
- `test/demo_store_test.dart` — demo seed consistency, and that the in-memory
  store streams live and folds new ratings into the aggregate.
- `test/widget_test.dart` — the setup screen renders when credentials are
  missing.

## Static analysis

```bash
flutter analyze     # expect: No issues found!
```

`build/` and `ios/` are excluded from analysis (see `analysis_options.yaml`) so
third-party generated sources don't create noise.

## Running against real Firebase

Once you've filled in the `FIREBASE_*` values in `.env` (see
[`SETUP.md`](SETUP.md)) and deployed rules, just run without the demo flag:

```bash
flutter run
```

The app initialises Firebase, signs in anonymously, and the map shows live data.
If any Firebase value is still a `TODO`, the app shows the setup screen instead
of crashing.
