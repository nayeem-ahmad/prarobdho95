# Merge Home and Updates

**Date:** 2026-12-15  
**Status:** Approved

## Intent

Members open the app and see the welcome/picnic CMS and the batch feed (polls, photos, posts) without switching tabs.

## Goals

- One Home destination: CMS sections, then the full Updates feed (pagination, scheduled block for admins, likes, comments, web grid, poll cards).
- Drop Updates from the web rail and mobile bar.
- `/updates` opens Home (`/`).
- Admins still Create Post; after posting, stay on Home and refresh the feed.
- Admin Edit Home stays in Admin.

## Non-goals

- No change to Directory, Feedback, Notices, or Home CMS types.
- Feedback stays a web rail tab and a mobile profile-menu item.
- No new Home section type that pulls from posts.
- Do not bump `VERSION` / `pubspec.yaml`.

## Anti-goals

- Two scroll areas (CMS stuck, feed in a nested box).
- Empty-feed screen that hides the welcome/event cards.
- Losing Create Post for groupAdmin+.

## Constraints

- Flutter web + mobile; path URL strategy; `HomeNav` / `AppPaths`.
- Home CMS is `siteContent/home` via `HomeContentService` / `HomeSectionsView`.
- Feed is `UpdatesScreen` / `PostService` page size 10.
- Create Post remains groupAdmin+ (`HomeNav.canPost`).

## Approaches

1. **CMS + full feed on Home; Updates tab goes away** (chosen).
2. Keep both tabs; Home only previews posts.
3. Feed is Home; CMS becomes pins.

## Product

```
[Home | Directory | Feedback | Admin]

Welcome back, Nayeem
[Welcome / picnic / news — existing CMS, max width 760]

Latest from the batch
[poll card] [photo] [photo]
```

- Web title: Home. Create Post in the header on Home.
- Mobile members: Home, Directory.
- Mobile admins: Home, Post, Directory.
- One `CustomScrollView`: greeting + CMS slivers, heading **Latest from the batch**, then feed slivers.
- CMS stays centered at 760px; the feed uses the current full-width grid.
- Home CMS can show immediately (fallback welcome while the stream loads); the feed may still be loading underneath.
- Empty posts: keep CMS + heading + “No updates yet” / “Be the first to share an update!”.
- `HomeNavTab.updates` stays in the enum for old links; it is not a tab. `resolveSignedIn('/updates')` → `/`.
- Web Create Post shows on Home. After create, go Home and reload the feed.

## Left to the builder

Sliver split of `HomeSectionsView` / `UpdatesScreen` internals, as long as the page is one scroll and the feed behavior stays.
