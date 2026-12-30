# Multi-photo layouts and short-text backgrounds

**Date:** 2026-12-30  
**Status:** Approved (yolo)

## Intent

Create Post can attach several photos with a chosen collage, or (for a short caption with no photos) a Facebook-style solid color or generated background.

## Goals

- Up to 10 photos per post; Gallery multi-picks; Camera adds one.
- Named collage layouts with a live composer preview.
- Reorder and remove photos before save.
- Short text (≤ 120 chars), no photos, no poll: solid colors and generated templates.
- Same rendering on composer, Home (mobile + desktop), and post detail.
- Existing `imageUrl`-only posts still show.

## Non-goals

- Video in posts, photo-only posts, member-uploaded custom backgrounds, flattened collage JPEGs, VERSION bump.

## Approaches

1. **Shared collage + painted templates, extra Firestore fields (chosen).**
2. Grid-only now, backgrounds later.
3. Flatten to one Cloudinary JPEG at submit.

## Product

See plan `docs/superpowers/plans/2026-12-30-post-media-backgrounds.md`.

## Data

`posts/{id}` additive: `imageUrls` (string[], max 10), `imageLayout` (string), `textBackground` `{kind, id}`. Keep `imageUrl` as the first photo.

## Anti-goals

- Photos and a text background on the same post.
- Backgrounds on long text or polls.
- Blanking old single-image posts.
