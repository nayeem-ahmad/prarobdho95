# Shareable post URLs

**Date:** 2026-12-16  
**Status:** Approved

## Intent

Opening a post gives a URL a member can copy or send. The same URL opens that post in the browser after sign-in.

## Goals

- Opening a post sets the path to `/posts/{firestorePostId}`.
- Canonical share URL: `https://prarobdho95.org/posts/{id}`.
- Visiting the URL (web, or from the Android/iOS app via the browser) opens that post.
- Every member can Share from the post menu. Web copies the URL. The mobile app uses the system share sheet with that URL.
- Missing or unreadable posts show “This post is no longer available” and return to Home.
- Signed-out visits keep the path, sign in, then open the post.

## Non-goals

- Native Android App Links / iOS Universal Links.
- Per-post Open Graph previews.
- Bumping `VERSION` / `pubspec.yaml` version numbers in the feature commit.

## Anti-goals

- A shared link that dumps the member on Home with the post closed.
- Share only for authors/admins.

## Approaches

1. **Path `/posts/{id}` overlay on Home** (chosen). Matches existing path routing (`/directory`, `/notifications`).
2. Query `/?post=`. Current `AppPaths.normalize` strips query.
3. Native app links. The request is to open the link in the browser.

## Product

- Web address bar becomes `https://prarobdho95.org/posts/{id}` while the post overlay is open. Close returns to Home.
- Desktop overlay keeps the existing dialog chrome. Phone web and the mobile app use a full-screen post.
- Overflow ⋮ is visible to every member and includes Share.
