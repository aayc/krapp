# Architecture Decision Records (ADRs)

Short records of the meaningful choices, so future maintainers know *why* the
code is the way it is. Newest concerns first.

---

## ADR-0001 — Flutter for a native-feeling iOS app

**Decision:** Build the app in Flutter (Material 3), targeting iOS first.

**Context:** The brief asks for a "very clean Flutter that looks native," fast
and optimized. Flutter gives one codebase, 60/120fps rendering, and an easy path
to Android later. Material 3 is tuned (see ADR-0006) to feel light and iOS-like.

**Consequences:** We accept Flutter's non-native widgets in exchange for velocity
and a single codebase. The project is scaffolded iOS-only (`--platforms=ios`);
adding Android later is `flutter create --platforms=android .` plus a Maps key.

---

## ADR-0002 — Firebase Realtime Database + Storage as the backend

**Decision:** Use Firebase RTDB for data, Storage for images, all on the free
Spark plan.

**Context:** Requirement was explicitly Firebase + free tier. RTDB gives live
sync out of the box (perfect for a shared map) and offline persistence.

**Consequences:** RTDB has **no native geo query** — mitigated by storing a
geohash now and streaming-all for the MVP (ADR-0004). Denormalized aggregates
(ADR-0005) compensate for RTDB's lack of server-side aggregation.

**Alternatives considered:** Cloud Firestore has better querying but the brief
specified Realtime Database, and RTDB's live-tree model fits a single shared map
well.

---

## ADR-0003 — Anonymous authentication

**Decision:** Sign every user in anonymously on first launch.

**Context:** Security rules need an owner UID to attribute submissions and gate
writes, but a utility app shouldn't put a login wall in front of a map.

**Consequences:** Zero-friction, free, and every write has an owner. Downsides:
a user who reinstalls gets a new UID (loses "my submissions" linkage), and there
is no cross-device identity. Firebase supports **upgrading** an anonymous
account to Apple/Google sign-in later without data loss — the intended path if
profiles are added.

---

## ADR-0004 — Stream-all restrooms + client-side clustering (for now)

**Decision:** The map subscribes to the entire `/restrooms` collection and
relies on `google_maps_flutter`'s native cluster manager.

**Context:** RTDB can't do bounding-box queries directly; doing geohash range
queries correctly requires computing multiple covering ranges. For an MVP with
modest data this is premature complexity.

**Consequences:** Simple, fully live, and fast for thousands of pins thanks to
native clustering. It won't scale to very large datasets. **Mitigation baked in:**
every restroom stores a `geohash`, and the read path is isolated to
`RestroomRepository.watchAll()`. Swapping to a viewport-bounded geohash query is
a one-method change with no model/UI impact.

---

## ADR-0005 — Denormalized rating aggregate via transaction

**Decision:** Store `averageRating` + `reviewCount` on each restroom and update
them incrementally inside an RTDB transaction when a review is added.

**Context:** The map/list must show ratings without reading every review. RTDB
has no server aggregation.

**Consequences:** O(1) updates, concurrency-safe, cheap reads. Assumes reviews
are **append-only**, which the security rules enforce. Editing/deleting reviews
would require a different aggregation strategy (recompute, or track `ratingSum`).

---

## ADR-0006 — Riverpod 3 for state & DI

**Decision:** Use Riverpod for dependency injection and to expose live data as
`AsyncValue` streams; keep ephemeral form state local.

**Context:** We need testable wiring (swap repositories in tests) and a clean way
to turn RTDB streams into UI. Riverpod does both with minimal boilerplate and no
`BuildContext` coupling.

**Consequences:** One `providers.dart` describes the whole graph. We avoid
legacy `StateProvider`/`StateNotifier`; forms use plain `StatefulWidget` state
because they don't need to be shared.

---

## ADR-0007 — "Pan a centre pin" for placing a restroom

**Decision:** Adding a restroom enters a mode with a fixed pin over the map
centre; the user pans the map to position it, then confirms.

**Context:** Tap-to-drop is imprecise on a phone (finger occludes the target).
Panning under a fixed reticle is the pattern used by ride-share and maps apps and
yields pixel-accurate placement.

**Consequences:** One extra confirm step, much better accuracy. The chosen
`LatLng` is read from the live camera target on confirm.

---

## ADR-0008 — On-device image compression before upload

**Decision:** Compress review photos to ≤1600px / JPEG q70 client-side before
uploading to Storage.

**Context:** Phone photos are multi-MB; uploading them raw is slow and eats the
free Storage/bandwidth quota fast.

**Consequences:** Dramatically smaller uploads, faster reviews, lower cost, at a
minor quality cost that's invisible for restroom reference photos. Enforced
again server-side by a 5MB cap in the Storage rules.

---

## ADR-0009 — Cute pastel design language

**Decision:** A soft, friendly visual language: a bubblegum-pink brand with
lavender + mint accents, pastel surfaces, large rounding, and pill-shaped
buttons (`lib/core/theme/app_theme.dart`). Map pins are custom-drawn pastel
teardrops (`lib/features/map/widgets/cute_markers.dart`) coloured by rating
(lavender = unreviewed, coral/peach/mint by score).

**Context:** "Krapp" is a lighthearted utility; a playful look fits the brand and
makes a mundane task pleasant, while staying legible.

**Consequences:** The scheme is hand-tuned (not purely `fromSeed`) to hit exact
pastels, so contrast was checked manually. Custom markers are rendered to
bitmaps once at startup and cached by rating bucket.

---

## ADR-0010 — Address search + honest "in view" count

**Decision:** The map has a geocoding search bar so users can jump to any
place/address instead of depending on GPS (`GeocodingService`, platform geocoder
by default; an offline gazetteer in demo mode). The header count reflects
restrooms **within the current visible map region**, recomputed as the camera
settles — not a raw total of all restrooms.

**Context:** Location permission may be denied/unavailable, and a static total
labelled "nearby" is misleading (it doesn't change as you move).

**Consequences:** The count is computed from `getVisibleRegion()` on camera idle
and when data changes, so it's always truthful about what's on screen. Geocoding
requires a network in normal mode; failures surface a gentle snackbar.

---

## ADR-0011 — Snappy motion language via a tiny in-house toolkit

**Decision:** Delightful-but-quick motion built from a small reusable toolkit
(`lib/features/common/delight.dart`) instead of an animation package:

- **PopIn** — scale+fade entrance with an ease-out-back overshoot; siblings
  stagger ~60–130ms apart (search bar, chips, buttons, sheet contents).
- **Squishy** — interactive elements scale down while pressed and spring back
  (elastic-out), paired with a light haptic tick.
- **Bob** — gentle idle loop on the placement pin to invite panning.
- **SnappySwitcher** — scale+fade swap for live text (the "in view" counter).
- Star selection bounces newly selected stars (elastic tween keyed on state)
  with selection-click haptics; key confirmations fire medium-impact haptics.

**Context:** The pastel brand (ADR-0009) wants playful motion, but a utility app
must stay fast. All durations are ≤500ms and entrances only run on mount, so
motion never blocks interaction. A dependency (e.g. flutter_animate) wasn't
worth it for four small widgets.

**Consequences:** One consistent motion vocabulary across screens, unit-testable
(see `test/delight_test.dart`). Buttons that need a custom squish (map's main
CTA) are hand-styled containers rather than `FilledButton`s so the gesture and
the squish share one recognizer.

---

## ADR-0012 — Identity-lite local accounts (name + gender) driving the theme

**Decision:** A no-signup "account": first name, last initial, and gender
(male / female / non-binary), collected on first launch and stored **only on
the device** (SharedPreferences), never in Firebase. It is used two ways:

1. Reviews are signed with the display name ("Aaron C."), denormalised onto
   the review record via the existing `authorLabel` field.
2. Gender selects the app-wide pastel flavor: **female → pink, male → blue,
   non-binary → orange** (`ThemeFlavor` in `app_theme.dart`).

Typography is **Lato** across the app, bundled as assets (300/400/700/900) so
it renders offline with no runtime font fetch.

**Context:** Reviews felt anonymous and impersonal, but a real auth system
(email/password) would contradict ADR-0003's zero-friction stance. A local
profile adds personality (and a personalised theme) at zero backend cost or
PII exposure — the only thing that leaves the device is the label a user
publishes with a review.

**Consequences:**
- Onboarding gates the map (`app.dart`): setup error → profile missing → map.
- The profile is device-local: reinstalling forgets it, and it does not sync
  across devices. Changing the name doesn't rewrite past reviews (labels are
  denormalised at write time) — the edit screen says so.
- The theme swaps live when the profile changes (MaterialApp animates it).
- `sharedPreferencesProvider` is overridden in `main()`; `ProfileController`
  tolerates a missing override by treating it as "no profile yet".

---

## ADR-0013 — Google Places Text Search for the search bar, chained fallback

**Decision:** The map search resolves queries through a chain
(`ChainedGeocodingService`):

1. **Google Places Text Search** (`GooglePlacesService`, Places API (New),
   reusing `GOOGLE_MAPS_API_KEY` from `.env`) — handles free-form input the
   way Google Maps does: "Yellowstone", "Eiffel Tower", full addresses.
   Results include a **viewport**, which the map frames instead of a fixed
   zoom, and a display name shown in a confirmation snackbar. Requests are
   biased (not filtered) towards the current camera position and use a field
   mask to stay on the cheapest billing tier, one result per query.
2. **OS geocoder** (`PlatformGeocodingService`, CLGeocoder) — fallback when
   the key is missing, offline, or the Places API isn't enabled on the key.
3. Demo mode keeps the offline gazetteer (`DemoGeocodingService`).

**Context:** The original platform/Geocoding-API approach only resolved
addresses and cities; the classic Geocoding API returns ZERO_RESULTS for bare
landmark names like "Yellowstone" (verified against the live API). Places
Text Search resolves them correctly.

**Consequences:** Landmark search needs "Places API (New)" enabled on the
Maps key (docs/SETUP.md); costs stay in the free monthly credit at this
app's usage. Every service failure degrades gracefully down the chain, so
search never hard-fails — worst case it behaves like the old address-only
search.
