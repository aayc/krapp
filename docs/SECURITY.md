# Security

This documents the server-side rules that protect Krapp's data, the threat model
they address, and known limitations. **The client is never trusted** — these
rules are the real enforcement boundary.

Rules live in [`database.rules.json`](../database.rules.json) and
[`storage.rules`](../storage.rules) and are deployed with
`firebase deploy --only database,storage`.

## Realtime Database rules

### Access model

- **Read:** any signed-in user (anonymous counts). Restroom data is
  community-shared, so all authenticated users can read the map and reviews.
- **Write:** authenticated, and constrained by the shapes below.

### `/restrooms/{id}`

Exactly two writes are legal:

1. **Create** — the node doesn't exist yet and `createdBy == auth.uid`. You can
   only create pins owned by yourself.
2. **Update** — the node exists and **only the rating aggregate may change**.
   The rules assert that `name`, `latitude`, `longitude`, `geohash`, `category`,
   `createdBy`, and `createdAt` are byte-for-byte identical to the stored node.
   This is the review transaction's write path: a reviewer (not the creator) can
   bump `averageRating`/`reviewCount` but cannot move, rename, or reclassify a
   restroom.

**Deletes are rejected** (neither branch matches a delete).

Every write is `.validate`-checked for required children and correct
types/ranges (lat/lng bounds, rating 0–5, string length caps, etc.), and
`$other: { ".validate": false }` blocks unknown fields.

### `/reviews/{restroomId}/{reviewId}`

- **Append-only.** Create is allowed only when the node doesn't already exist and
  `authorId == auth.uid`. Edits and deletes are rejected — this is what keeps the
  denormalized aggregate (ADR-0005) honest.
- Validated: `rating` is 1–5, `text` ≤ 800 chars, `authorId == auth.uid`,
  `createdAt` present, image URLs are strings.

## Storage rules

- Writes to `review_images/{restroomId}/{reviewId}/{file}` require auth, an
  image content-type, and size < 5 MB.
- Reads are open (images are shown publicly in-app via tokened download URLs).
- Everything outside `review_images/**` is denied.

## Threat model & mitigations

| Threat | Mitigation |
| --- | --- |
| Anonymous vandal moving/renaming a pin via the aggregate update | Core fields are frozen on update; only aggregate fields may change. |
| Forged reviews under someone else's identity | `authorId` must equal `auth.uid`. |
| Rating inflation by editing/removing reviews | Reviews are append-only (no edit/delete). |
| Oversized or non-image uploads | 5 MB cap + content-type check in Storage rules. |
| Junk/oversized text fields | Length + type `.validate` on every field. |
| Unknown/garbage fields injected | `$other: { ".validate": false }`. |

## Known limitations (honest list)

- **Aggregate trust.** Any authenticated user performs the aggregate update
  (that's inherent to a client-run transaction). The rules freeze identity
  fields, but a determined user could still submit an out-of-band rating value
  within 0–5. For higher trust, move the aggregate update to a **Cloud Function**
  triggered on review creation (requires the Blaze plan) and make the aggregate
  fields read-only to clients.
- **`description`/`amenities` are mutable on update.** They're not in the frozen
  set, so a reviewer's transaction *could* technically alter them. In practice
  the client transaction preserves them; tighten the rule if this matters.
- **No rate limiting / abuse controls.** RTDB rules can't rate-limit. For public
  launch, add App Check and/or Cloud Functions moderation.
- **Anonymous identity is per-install.** Reinstalling loses authorship linkage.

## Hardening checklist for production

- [ ] Enable **Firebase App Check** (DeviceCheck/App Attest on iOS) on RTDB &
      Storage to block non-app clients.
- [ ] Restrict the Google Maps key to the iOS bundle id and the Maps SDK only.
- [ ] Move rating aggregation to a Cloud Function; make aggregate fields
      client-read-only.
- [ ] Add content moderation for review text/images.
- [ ] Consider upgrading anonymous auth to a real provider for accountability.
