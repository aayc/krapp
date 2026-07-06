# Setup guide

This walks you from a fresh machine to a running Krapp build. It has three
parts: **toolchain**, **Firebase**, and **Google Maps**. The app runs and shows
a "Finish setup" screen until Firebase + Maps are configured, so you can verify
the toolchain first.

> **Just want to see the app?** You can skip Firebase entirely and run in
> **demo mode** (seeded sample data, no backend):
> `flutter run --dart-define=DEMO_MODE=true` (or `./tool/run_demo.sh`). See
> [`TESTING.md`](TESTING.md). You still need the Maps key (section 3) for tiles.

---

## 1. Toolchain

Krapp targets **iOS** and is built with Flutter. You need macOS with Xcode.

| Tool | Version used | Install |
| --- | --- | --- |
| Xcode | 16+ | App Store |
| Flutter | 3.44+ (Dart 3.12+) | https://docs.flutter.dev/get-started/install/macos |
| CocoaPods | 1.16+ | `brew install cocoapods` |
| Firebase CLI | latest | `npm install -g firebase-tools` |
| FlutterFire CLI | latest | `dart pub global activate flutterfire_cli` |

If Flutter was installed by cloning the SDK, make sure it's on your `PATH`:

```bash
export PATH="$HOME/development/flutter/bin:$PATH"   # add to ~/.zshrc
flutter doctor            # should show Flutter + Xcode ok
```

Fetch packages and confirm the project is healthy:

```bash
cd krapp
flutter pub get
flutter analyze           # expect: No issues found!
flutter test              # expect: All tests passed!
```

At this point `flutter run` will launch the app and show the **Finish setup**
screen — that's expected until the next two sections are done.

---

## 2. Firebase (Realtime Database + Storage + Auth)

Everything here fits comfortably in Firebase's **free (Spark) plan**.

### 2.1 Create the project

1. Go to the [Firebase console](https://console.firebase.google.com/) → **Add
   project**. Name it e.g. `krapp`.
2. In the project, click the **iOS+** icon to register an app. Use bundle id
   **`com.krapp.krapp`** (matches `ios/Runner.xcodeproj`). You can skip
   downloading the plist — `flutterfire configure` handles it.

### 2.2 Enable the services

In the console:

- **Build → Authentication → Get started → Sign-in method → Anonymous → Enable.**
- **Build → Realtime Database → Create Database.** Pick a location; start in
  *locked mode* (we deploy real rules in step 2.4).
- **Build → Storage → Get started.** Accept the default bucket.

### 2.3 Put the Firebase config in `.env`

Krapp reads **all** secrets from a gitignored `.env` at the repo root (Firebase
config *and* the Maps key), rather than hardcoding them in
`lib/firebase_options.dart`. Copy the template and fill it in:

```bash
cp .env.example .env    # if you don't already have a .env
```

Get the values from the console (**Project settings → General → Your apps → iOS
app**), or run `flutterfire configure` once and copy the values it prints. Then
fill the `FIREBASE_*` keys in `.env`:

```dotenv
FIREBASE_IOS_API_KEY=AIza...
FIREBASE_IOS_APP_ID=1:1234567890:ios:abc123
FIREBASE_MESSAGING_SENDER_ID=1234567890
FIREBASE_PROJECT_ID=krapp-xxxx
FIREBASE_STORAGE_BUCKET=krapp-xxxx.appspot.com
# Realtime Database URL — find it on the Realtime Database page in the console.
FIREBASE_DATABASE_URL=https://krapp-xxxx-default-rtdb.firebaseio.com
FIREBASE_IOS_BUNDLE_ID=com.krapp.krapp
```

Notes:
- `.env` is bundled as a Flutter asset so `flutter_dotenv` can read it at
  runtime. It's gitignored — never commit it.
- Until every `FIREBASE_*` value is filled (no `TODO`s), the app shows the
  **Finish setup** screen instead of crashing.
- You don't need `GoogleService-Info.plist`; the app passes options explicitly.

### 2.4 Deploy security rules

The rules in `database.rules.json` and `storage.rules` enforce ownership and
validation (see [`SECURITY.md`](SECURITY.md)). Point the CLI at your project and
deploy:

```bash
# set the default project (edits .firebaserc)
firebase use --add            # pick your project, alias "default"

firebase deploy --only database,storage
```

---

## 3. Google Maps (iOS)

Google Maps has a recurring free usage credit that comfortably covers
development and small apps.

1. In [Google Cloud Console](https://console.cloud.google.com/), select (or
   create) a project — you can reuse the one Firebase created.
2. **APIs & Services → Enable APIs → Maps SDK for iOS → Enable.**
   Also enable **Places API (New)** — the search bar uses Places Text Search
   to resolve free-form queries ("Yellowstone", "Ferry Building"). Without it
   the app silently falls back to the OS geocoder (addresses/cities only).
3. **APIs & Services → Credentials → Create credentials → API key.**
4. **Restrict the key** (recommended): Application restriction → *iOS apps* →
   add bundle id `com.krapp.krapp`; API restriction → *Maps SDK for iOS* +
   *Places API (New)*.
5. Put the key in a **`.env`** file at the repo root (this file is gitignored):

```dotenv
GOOGLE_MAPS_API_KEY=AIza...your_ios_key
```

6. Generate the iOS secrets config from `.env`:

```bash
./tool/gen_ios_secrets.sh
```

### How the key flows (no secrets in git)

```
.env (GOOGLE_MAPS_API_KEY)
  └─ tool/gen_ios_secrets.sh
       └─ ios/Flutter/Secrets.xcconfig   (GMS_API_KEY = …, gitignored)
            └─ included by Debug/Release.xcconfig  → build setting GMS_API_KEY
                 └─ Info.plist  GMSApiKey = $(GMS_API_KEY)   (substituted at build)
                      └─ AppDelegate.swift  GMSServices.provideAPIKey(...)
```

The committed `Info.plist` only contains the `$(GMS_API_KEY)` reference, never
the key itself. Re-run `./tool/gen_ios_secrets.sh` whenever `.env` changes. If
the key is missing, the map tiles render blank/grey but the app still runs.

---

## 4. Run

```bash
open -a Simulator            # or plug in a device
flutter run                  # live Firebase data
# or, no backend needed:
flutter run --dart-define=DEMO_MODE=true    # seeded demo data
```

Grant the location permission when prompted to center the map on you. For the
full local testing/inspection workflow (demo mode, simulator screenshots, tests)
see [`TESTING.md`](TESTING.md).

### Troubleshooting

| Symptom | Fix |
| --- | --- |
| "Finish setup" screen | A `FIREBASE_*` value in `.env` is still `TODO`/empty (see 2.3). |
| Grey map, no tiles | `GOOGLE_MAPS_API_KEY` missing (`./tool/gen_ios_secrets.sh`), or "Maps SDK for iOS" not enabled. Restart the simulator if overlays render but tiles stay grey. |
| `Permission denied` writing data | Security rules not deployed, or Anonymous auth disabled. |
| Database writes hang | `FIREBASE_DATABASE_URL` missing/wrong in `.env`. |
| Pod install errors | `cd ios && pod repo update && pod install`; ensure `platform :ios, '15.0'`. |
| Images don't upload | Storage not enabled, or Storage rules not deployed. |
