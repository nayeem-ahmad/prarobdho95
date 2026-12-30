# Album Delete and Viewer Zoom Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking. Skip per-task git commits (user forbids commits unless asked). Work on `main`. Skip isolated worktrees.

**Goal:** Let album contributors delete their own items (single and multi), keep the viewer filmstrip, and add working zoom.

**Architecture:** Permission lives on `GalleryMedia.canDelete`. Firestore media delete allows uploader or admin. Album grid gets select mode and injected `onDeleteMedia`. Viewer gets a delete action plus a `TransformationController` with zoom buttons; PageView scrolling is off while zoomed.

**Tech Stack:** Flutter, Firestore rules. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-30-album-delete-viewer-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Work on `main`. Skip isolated worktrees.
- `isAdmin` is admin or superAdmin only; groupAdmin is a member for delete.
- Cloudinary files are not deleted.
- User-facing copy stays Albums.

## Review Focus

- A member cannot delete another member’s media (rules and UI).
- groupAdmin cannot delete another member’s media.
- Pending user cannot delete own media.
- Admin can delete any media.
- After deleting the last item in the viewer, the viewer closes.
- Zoomed photo does not swipe to the next item until zoom is reset.
- Select mode tap does not open the viewer.
- Header count uses live media length after a member delete.

---

### Task 1: canDelete on GalleryMedia

**Files:**
- Modify: `lib/models/gallery_media.dart`
- Test: `test/gallery_test.dart`

**Interfaces:**
- Produces: `bool canDelete({required String uid, required bool isAdmin})` — true if `isAdmin`, or if `uid` is non-empty and equals `uploadedByUid`.

- [ ] **Step 1: Write failing tests** in `test/gallery_test.dart`: own true; other member false; empty uid false; admin any true.
- [ ] **Step 2: Run** `flutter test test/gallery_test.dart` — Expected: FAIL (`canDelete` missing).
- [ ] **Step 3: Implement** `canDelete` on `GalleryMedia`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: Firestore media delete rules

**Files:**
- Modify: `firestore.rules`
- Modify: `test/firestore.rules.test.mjs`

**Interfaces:**
- Consumes: existing `sampleMedia` / `seedGalleries` / `memberDb` / `member2Db` / `adminDb` / `groupAdminDb` / `pendingDb`.
- Produces: `match /media/{mediaId}` `allow delete` if `isAdmin()` or (`isApproved()` and `request.auth.uid == resource.data.uploadedByUid`).

- [ ] **Step 1: Write failing rules tests** for own succeed, other member fail, admin succeed, groupAdmin other fail, pending own fail.
- [ ] **Step 2: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"` — Expected: FAIL on member own-delete.
- [ ] **Step 3: Update** media `allow delete`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Album grid select and delete

**Files:**
- Modify: `lib/screens/gallery_detail_screen.dart`
- Modify: `lib/services/gallery_service.dart`
- Test: `test/gallery_detail_screen_test.dart`

**Interfaces:**
- Consumes: `GalleryMedia.canDelete`.
- Produces: `GalleryDetailScreen` optional `currentUserUid`, `onDeleteMedia: Future<void> Function(List<String> ids)?`. Select key `album-select`, cancel `album-select-cancel`, checkbox `album-media-check-{id}`, delete `album-delete-selected`. Confirm then call `onDeleteMedia` or `GalleryService.deleteMediaItems`. Header count is `mediaList.length`. Live path loads uid from `FirebaseService.currentUser`.
- Produces: `GalleryService.deleteMediaItems(String galleryId, Iterable<String> mediaIds) -> Future<bool>` deletes docs then recounts stats (ignore gallery-doc permission errors).

- [ ] **Step 1: Write failing widget tests:** member sees Select when they have an item; Select then tap own tile does not open; checkbox appears; Delete 1 confirm calls `onDeleteMedia` with that id; other member’s tile has no checkbox; admin can select any; header shows live count `2 Photos & Videos` from injected media.
- [ ] **Step 2: Run** `flutter test test/gallery_detail_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** select mode, delete, live count, `deleteMediaItems`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 4: Viewer delete and zoom

**Files:**
- Modify: `lib/screens/media_viewer_screen.dart`
- Test: `test/media_viewer_screen_test.dart`

**Interfaces:**
- Consumes: `GalleryMedia.canDelete`, optional `isAdmin` (default false), optional `onDelete: Future<void> Function(GalleryMedia media)?`.
- Produces: delete button key `photo-delete` when current item is deletable. Confirm then `onDelete`. Zoom keys `album-zoom-in`, `album-zoom-out`, `album-zoom-reset`. Scale label `album-zoom-label` (`1×` / `2×` / `4×`). `TransformationController`; PageView `NeverScrollableScrollPhysics` when scale > 1; reset zoom on page change. Filmstrip unchanged (`album-filmstrip`).

- [ ] **Step 1: Write failing tests:** owner sees delete, other viewer does not, admin sees delete on others; tap delete confirm calls `onDelete`; zoom-in changes label 1× → 2×; filmstrip still present.
- [ ] **Step 2: Run** `flutter test test/media_viewer_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** delete + zoom; pass `isAdmin` / `onDelete` from `GalleryDetailScreen` and `AlbumMediaByIdScreen`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 5: Full suite

- [ ] **Step 1: Run** `flutter test` — Expected: All tests passed.
- [ ] **Step 2: Run** firestore rules tests — Expected: exit 0.
