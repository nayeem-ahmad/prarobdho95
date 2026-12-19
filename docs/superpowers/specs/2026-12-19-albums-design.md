# Albums

**Date:** 2026-12-19  
**Status:** Approved (per-album contribution toggle)

## Intent

Rename Memories to Albums, put Albums on the web left rail, and let admins decide which albums members may add photos and videos to. Uploads take a comment per file plus one overall comment for the batch.

## Goals

- User-facing copy says **Albums**, not Memories.
- Web left rail: Home, Directory, Messages, **Albums**, Feedback, (Admin). Path `/albums`.
- Mobile: Albums in the profile menu (same pattern as Feedback), not a bottom tab.
- Admins create, edit, publish, and set **Allow members to add photos and videos**.
- Members upload images/videos only when the album is published and that switch is on.
- Admins can still add files to a published album when the switch is off.
- Upload: optional overall comment plus optional comment per file.
- Existing galleries with no `allowContributions` field stay open.

## Non-goals

- Members creating albums.
- Renaming the Firestore collection (`galleries` stays).
- Comments after upload (threaded discussion).
- Shareable album URLs.
- Bumping `VERSION` / `pubspec.yaml`.

## Anti-goals

- Closing existing published galleries because the new field is missing.
- Hiding Albums from members (it must not stay admin-only).

## Approaches

1. **Per-album contribution toggle** (chosen). Admin grants uploads per album. Missing field = true.
2. Every published album stays open. Simpler; ignores “allow users to contribute.”
3. New `albums` collection. Breaks existing galleries.

## Product

Web rail item **Albums** → published album list → album grid → add files when allowed.

Admin → **Albums** (was Manage Memories) → create/edit: title, description, date, cover, Publish, **Allow members to add photos and videos** (default on).

Upload dialog:

```
Overall comment (optional)
  [                                        ]

file1.jpg     [Comment for this file      ]
file2.mp4     [Comment for this file      ]
```

Viewer shows overall comment, then the file comment.

Mobile profile menu: My Profile, Albums, Feedback, …

`/memories` resolves to `/albums`.

## Data

`galleries/{id}.allowContributions` bool. Missing reads as true.

`galleries/{id}/media/{id}.caption` — per-file comment.  
`galleries/{id}/media/{id}.overallComment` — same batch overall comment on each file.

## Left to the builder

Widget layout, exact keys, and whether `AlbumsScreen` injects galleries in tests the way Feedback does.
