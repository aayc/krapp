# Krapp — Knowing Restrooms App

> A clean, fast, native-feeling map for finding and reviewing restrooms. Drop a
> pin where a restroom is, describe it, and leave a 1–5 star review with photos.

Krapp is a Flutter iOS app backed entirely by Firebase's free tier (Realtime
Database + Storage + Anonymous Auth) and Google Maps.

---

## Features

- **Live map of restrooms** with native marker clustering for smooth panning
  even with lots of pins. Pins are colour-coded by rating.
- **Add a restroom** by panning a precise centre pin over the exact spot, then
  tagging its category (café, park, gas station, …) and amenities (baby
  changing, wheelchair accessible, free, key required, …).
- **Reviews** with a 1–5 star rating, free text, and up to 5 photos. Photos are
  compressed on-device before upload to stay fast and free-tier friendly.
- **Ratings roll up instantly** — each restroom shows its average and review
  count, kept correct under concurrency via an atomic transaction.
- **Works offline** — Realtime Database disk persistence serves the last-known
  map and reviews without a connection.
- **Identity-lite accounts** — no email or password, just first name + last
  initial + gender, stored only on-device. Reviews are signed "Aaron C."
- **Your color, your app** — gender picks the pastel theme: pink (female),
  blue (male), or orange (non-binary), in both light & dark modes.
- **Lato typography**, bundled so it renders offline.

## Tech stack

| Layer | Choice | Why |
| --- | --- | --- |
| UI | Flutter (Material 3) | One clean, native-feeling codebase |
| State | Riverpod 3 | Simple, testable dependency injection + streams |
| Map | `google_maps_flutter` (native clustering) | Fast, familiar, free-tier credit |
| Database | Firebase Realtime Database | Live sync, generous free tier |
| Files | Firebase Storage | Cheap image hosting, same project |
| Auth | Firebase Anonymous Auth | Ownership for security rules, zero friction |
| Location | `geolocator` | "Find restrooms near me" |

See [`docs/DECISIONS.md`](docs/DECISIONS.md) for the reasoning behind each choice.

## Quickstart

> Full, copy-pasteable instructions are in **[`docs/SETUP.md`](docs/SETUP.md)**.
> The app shows a friendly "Finish setup" screen until secrets are filled in.

**All secrets live in a single gitignored `.env`** (Firebase config + Maps key).
Start from the template:

```bash
# 1. Install the Flutter toolchain (see docs/SETUP.md) and fetch packages
flutter pub get

# 2. Create your .env and fill in the values (Firebase + Maps)
cp .env.example .env
#   -> set FIREBASE_* from `flutterfire configure` / the Firebase console
#   -> set GOOGLE_MAPS_API_KEY from Google Cloud (Maps SDK for iOS)

# 3. Sync the Maps key into the iOS build
./tool/gen_ios_secrets.sh

# 4. Deploy security rules
firebase deploy --only database,storage

# 5. Run on a simulator or device
flutter run
```

**Just want to look at the app?** Run in demo mode — seeded sample data, no
Firebase or credentials needed (Maps key still needed for tiles):

```bash
flutter run --dart-define=DEMO_MODE=true      # or: ./tool/run_demo.sh
```

See **[`docs/TESTING.md`](docs/TESTING.md)** for the local run/inspect workflow
(demo mode, simulator screenshots, tests).

## Project layout

```
lib/
  main.dart                 App entry: dotenv load, Firebase init, anon auth, run
  app.dart                  Root widget: theming + initial screen
  firebase_options.dart     Firebase config, read from .env at runtime
  core/                     Cross-cutting building blocks
    constants/              Restroom category & amenity taxonomies
    theme/                  Material 3 theme (light/dark, pink/blue/orange flavors)
    utils/                  Geohash, formatters, RTDB parsing helpers
  data/
    models/                 Restroom, Review, UserProfile (immutable + (de)serialization)
    repositories/           Repo interfaces + Firebase implementations
  services/                 Auth + Location interfaces (Firebase/geolocator impls)
  providers/                Riverpod DI graph (single source of wiring) + profile state
  demo/                     Demo mode: in-memory fakes, seed data, DI overrides
  features/                 Screens grouped by feature
    map/                    Home map + pin preview
    add_restroom/           Create-a-restroom form
    restroom_detail/        Detail + reviews list
    add_review/             Star + text + photo review form
    profile/                Onboarding / edit profile (name, gender → theme)
    common/                 Reusable widgets (stars, states, setup screen)
assets/fonts/               Bundled Lato (300/400/700/900)
tool/                       Dev scripts: gen_ios_secrets, run_demo, screenshot
.env.example                Template for secrets (copy to gitignored .env)
database.rules.json         Realtime Database security rules
storage.rules               Storage security rules
docs/                       Architecture, setup, testing, data model, decisions, security
```

## Documentation

- [`docs/SETUP.md`](docs/SETUP.md) — set up Firebase, Google Maps, and run the app.
- [`docs/TESTING.md`](docs/TESTING.md) — demo mode, simulator screenshots, tests.
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — layers, data flow, conventions.
- [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) — RTDB schema, Storage layout, indexes.
- [`docs/DECISIONS.md`](docs/DECISIONS.md) — architecture decision records (ADRs).
- [`docs/SECURITY.md`](docs/SECURITY.md) — security rules, threat model, hardening.

## Tests

```bash
flutter test        # unit + widget + demo-store tests (no Firebase needed)
flutter analyze     # static analysis (0 issues expected)
```
