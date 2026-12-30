# Multi-photo layouts and short-text backgrounds Implementation Plan

> **For agentic workers:** Native inline execution on `main` (yolo). Skip isolated worktrees and per-task commits.

**Goal:** Members can attach up to 10 photos with collage layouts, or apply a generated/solid background on short text posts.

**Architecture:** Additive Firestore fields on `posts`. Shared `PostImageCollage` and `PostBackgroundCanvas` in composer, feed, and detail. Templates are CustomPainters.

**Tech Stack:** Flutter, image_picker, Cloudinary, Firestore.

**Spec:** `docs/superpowers/specs/2026-12-30-post-media-backgrounds-design.md`

## Global Constraints

- Cap 10 photos; text still required.
- Photos XOR text background; no background with a poll.
- Edit can change photos, layout, and background.
- Templates painted in-app.
- Do not bump VERSION/pubspec.

## Review Focus

- Legacy `imageUrl`-only posts still render one photo.
- 5+ photos show four cells with +N on the last.
- Background drops when text exceeds 120 characters, photos are added, or a poll is added.
- Desktop card InkWell does not steal collage taps from the lightbox.
- `toFirestore` writes `imageUrl` as the first of `imageUrls`.
