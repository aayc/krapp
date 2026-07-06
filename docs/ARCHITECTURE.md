# Architecture

Krapp is a small app, so the architecture optimizes for **clarity and a single
obvious place for everything** rather than heavy abstraction. It's a layered,
feature-first Flutter app with Riverpod for dependency injection and streams.

## Layers

```
┌───────────────────────────────────────────────────────────┐
│  features/  (UI)                                            │
│  Screens & widgets. Read data via Riverpod providers,       │
│  call repositories for writes. No Firebase imports here.    │
├───────────────────────────────────────────────────────────┤
│  providers/  (wiring)                                       │
│  The Riverpod graph. Maps Firebase singletons → services   │
│  → repositories → UI-facing stream providers.               │
├───────────────────────────────────────────────────────────┤
│  data/repositories/  &  services/   (data access)          │
│  The ONLY code that talks to Firebase / device APIs.        │
│  Repositories return domain models & Streams.               │
├───────────────────────────────────────────────────────────┤
│  data/models/  &  core/   (domain + utilities)             │
│  Immutable models, (de)serialization, taxonomies, theme,   │
│  geohash, formatters, parsing helpers. No Flutter I/O.      │
└───────────────────────────────────────────────────────────┘
```

**Rule of thumb:** dependencies point downward only. UI never imports
`firebase_*`; it goes through providers → repositories. This keeps the UI
testable (swap a repository provider with a fake) and makes the Firebase
surface area auditable in one folder.

## Data flow

Reads are **live streams**; the UI is a function of the current database state.

```mermaid
flowchart TD
  subgraph Firebase
    RTDB[(Realtime Database)]
    ST[(Storage)]
    AUTH[(Anonymous Auth)]
  end

  RTDB -- onValue --> RR[RestroomRepository]
  RTDB -- onValue --> RVR[ReviewRepository]
  ST  -- upload/url --> SR[StorageRepository]
  AUTH --> AS[AuthService]

  RR --> P1[[restroomsProvider / restroomProvider]]
  RVR --> P2[[reviewsProvider]]

  P1 --> MAP[MapScreen]
  P1 --> DETAIL[RestroomDetailScreen]
  P2 --> DETAIL

  MAP -- pan pin --> ADDR[AddRestroomScreen]
  ADDR -- create() --> RR
  DETAIL --> ADDRV[AddReviewScreen]
  ADDRV -- addReview() --> RVR
  RVR -- upload --> SR
  RVR -- transaction --> RTDB
```

### Write paths

- **Create restroom** — `AddRestroomScreen` builds a `Restroom.draft`, calls
  `RestroomRepository.create`, which pushes a new key and writes the node.
- **Add review** — `AddReviewScreen` calls `ReviewRepository.addReview`, which:
  1. reserves a review push-key,
  2. uploads compressed images to Storage under that key,
  3. writes the review record (now referencing real image URLs),
  4. folds the new star rating into the restroom's `averageRating` /
     `reviewCount` via an **atomic transaction** (O(1), concurrency-safe).

  Ordering guarantees a review record never points at a missing image, and the
  aggregate can't be corrupted by simultaneous reviewers. See
  [`DATA_MODEL.md`](DATA_MODEL.md).

## State management (Riverpod 3)

- **`Provider`** for singletons/DI (Firebase instances, services, repositories).
- **`StreamProvider`** for live reads (`restroomsProvider`,
  `reviewsProvider(id)`, `restroomProvider(id)`), exposed to the UI as
  `AsyncValue` so screens render loading/error/data uniformly (see
  `features/common/async_views.dart`).
- **Local `StatefulWidget` state** for ephemeral form/UI state (the add-restroom
  form, placing mode on the map). Forms don't need global state, so we keep them
  simple and local.

All wiring lives in [`lib/providers/providers.dart`](../lib/providers/providers.dart)
— read that one file to understand the whole dependency graph.

## Feature module anatomy

Each feature under `lib/features/<name>/` owns its screen(s) and private
widgets. Shared widgets (stars, empty/error views) live in `features/common/`.
Cross-feature domain logic lives in `core/` or `data/`, never in a feature.

## Conventions

- **Models are immutable** with `fromMap` / `toMap` / `copyWith`. Enums persist
  by `.name`; unknown values degrade gracefully (`RestroomCategory.other`).
- **Defensive parsing.** RTDB is loosely typed, so all reads go through
  `core/utils/parse.dart` helpers — models never assume a field's type.
- **No narrating comments.** Comments explain *why* (trade-offs, invariants),
  not *what* the next line does.
- **The map never blocks on data.** Markers come from a stream; an empty or
  loading stream just shows an empty map with a spinner in the top pill.

## Scaling notes

The map currently streams the entire `/restrooms` collection and clusters
client-side — the right call for an MVP (simple, live, free-tier friendly). The
data is already **geohash-indexed**, so the growth path is to replace
`RestroomRepository.watchAll()` with a viewport-bounded geohash query. That's a
data-layer change only; models, providers, and UI are unaffected. See ADR-0004
in [`DECISIONS.md`](DECISIONS.md).
