# Album delete and viewer zoom

**Date:** 2026-12-30  
**Status:** Approved (yolo)

## Intent

Contributors can remove photos and videos they added to an album, one at a time or several at once. The single-item viewer stays easy to browse (filmstrip) and easy to zoom, including on web.

## Goals

- Uploader can delete own media; admin/superAdmin can delete any item.
- Album grid: Select → checkboxes on deletable items → Delete N with confirm.
- Single-item viewer: Delete when allowed, with confirm.
- Viewer keeps the bottom filmstrip. Add +/− zoom buttons. Pinch/trackpad zoom works; pan only when zoomed so swipe still changes photos.
- Album header photo count follows the live media list after a member delete.

## Non-goals

- Members deleting whole albums.
- Cloudinary file cleanup.
- Video playback.
- `VERSION` / `pubspec.yaml` bump.

## Anti-goals

- Members deleting someone else’s item.
- groupAdmin treated as album admin for delete.

## Approaches

1. **Own-item delete + admin any, select mode on the grid, zoom buttons on the existing viewer (chosen).** Matches Photos-style multi-delete and the filmstrip already in `MediaViewerScreen`.
2. Delete only from the viewer. No multi-select.
3. Anyone who contributed to the album can delete any item. Too broad.

## Product

**Who:** `GalleryMedia.canDelete(uid:, isAdmin:)` is true when `isAdmin` or `uploadedByUid == uid` (uid non-empty).

**Grid:** Select in the app bar when at least one item is deletable. In select mode, tap toggles a checkbox on deletable tiles only. Bottom bar Delete N. Confirm: `Delete this item?` / `Delete N items?`. Cancel leaves select mode.

**Viewer:** Delete icon when the current item is deletable. Confirm then remove; stay on the next item, or the previous if it was last, or pop if the album is empty. Zoom in/out/reset (1× → 2× → 4×). Reset zoom when the page changes. Filmstrip stays.

**Rules:** media `allow delete` if `isAdmin()` or (`isApproved()` and `request.auth.uid == resource.data.uploadedByUid`).

**Counts:** detail header uses `mediaList.length`. `deleteMedia` still tries to recount `mediaCount` / `contributorsCount`; member writes to the gallery doc may fail and are ignored.

## Left to the builder

Widget keys, confirm copy details, and whether batch delete uses a Firestore batch.
