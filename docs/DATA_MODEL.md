# Data model

Krapp stores structured data in **Realtime Database (RTDB)** and binary images
in **Firebase Storage**. This doc is the source of truth for the schema.

## Realtime Database layout

RTDB is a single JSON tree. Krapp uses two top-level collections, deliberately
kept **flat** (reviews are *not* nested inside restrooms) so the map can load
restrooms without downloading every review.

```
/restrooms
  /{restroomId}
    name           string   (≤100, may be "")
    latitude       number   (-90..90)
    longitude      number   (-180..180)
    geohash        string   (≤12, precision-9 encode of lat/lng)
    category       string   (RestroomCategory.name, e.g. "cafe")
    amenities      [string] (Amenity.name values)
    description    string   (≤500, may be "")
    createdBy      string   (author uid)
    createdAt      number   (epoch ms)
    averageRating  number   (0..5, DENORMALIZED)
    reviewCount    number   (≥0, DENORMALIZED)

/reviews
  /{restroomId}
    /{reviewId}
      rating       number   (1..5)
      text         string   (≤800, may be "")
      imageUrls    [string] (Storage download URLs)
      authorId     string   (== auth uid)
      authorLabel  string   (≤60, defaults "Anonymous")
      createdAt    number   (epoch ms)
```

Keys `{restroomId}` and `{reviewId}` are **RTDB push keys** — chronologically
sortable, globally unique, generated client-side by `ref.push()`.

### Why flat, not nested?

If reviews lived under `/restrooms/{id}/reviews`, then a plain read of
`/restrooms` for the map would pull down all reviews and images metadata too.
Keeping `/reviews` separate means:

- the map reads only lightweight restroom nodes;
- a detail screen subscribes to exactly one restroom's reviews;
- the denormalized `averageRating`/`reviewCount` on the restroom give the map
  ratings for free, with no review reads.

## The rating aggregate (denormalization)

`averageRating` and `reviewCount` are duplicated onto each restroom so lists and
the map never have to read the review list. They're maintained incrementally:

```
newCount = count + 1
newAvg   = (avg * count + rating) / newCount
```

This runs inside `ReviewRepository._foldRatingIntoAggregate` as an **RTDB
transaction** on the restroom node, so two people reviewing at the same time
can't clobber each other's counts. It's O(1) — the full review list is never
re-summed.

**Trade-off:** because it's incremental, the aggregate assumes reviews are
append-only (the security rules enforce this — no edits/deletes). If you later
allow editing/deleting reviews, switch to recomputing from the review list in
the transaction, or maintain a running `ratingSum` field.

## Indexes

Declared in `database.rules.json`:

- `/restrooms` → `.indexOn: ["geohash", "createdAt"]`
  - `createdAt` for recency ordering.
  - `geohash` reserved for the future viewport query (ADR-0004).
- `/reviews/{restroomId}` → `.indexOn: ["createdAt"]` for ordering.

## Storage layout

```
review_images/
  /{restroomId}
    /{reviewId}
      /{uuid}.jpg      ← one object per photo
```

- Grouping by restroom/review makes a review's images easy to find and to clean
  up (delete the `{reviewId}` folder to remove a review's photos).
- Images are **compressed on-device** (max 1600px, JPEG q70) before upload to
  keep them small — fast uploads and free-tier friendly.
- The app stores each object's **download URL** in the review's `imageUrls`.

## Validation

Types, ranges, and lengths above are enforced server-side by the security rules
(see [`SECURITY.md`](SECURITY.md)) *and* mirrored client-side in the model
constructors (`Restroom.draft`, `Review.draft` clamps rating to 1–5, trims
strings, etc.). Never trust the client — the rules are the real gate.

## Evolving the schema

- Enums persist by name. **Append** new `RestroomCategory` / `Amenity` values;
  never rename or remove existing ones (old data would fail to parse). Parsing
  is tolerant: unknown categories map to `other`, unknown amenities are dropped.
- Adding an optional field is backward-compatible (parsers default it). Add a
  matching `.validate` rule if it's user-writable.
