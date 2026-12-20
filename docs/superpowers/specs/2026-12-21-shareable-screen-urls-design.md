# Shareable screen URLs

**Date:** 2026-12-21  
**Status:** Proposed

## Intent

Every durable screen on the web app has a path in the address bar. Copying that URL (or using Copy link / Share) sends another signed-in member to the same screen.

## Why

Members already send post links. They also send Directory, Albums, Messages, Feedback, and Admin views by describing them in chat. The address bar should be the share mechanism for those screens too.

## Goals

- Opening a screen sets a stable path under `https://prarobdho95.org`.
- Visiting that path after sign-in opens the same screen.
- Signed-out visits keep the path, show sign-in, then continue (already true).
- Web header has Copy link. Member, album, photo, and post screens also have Share (web copies; native uses the share sheet).
- Missing or forbidden resources show a snackbar and open the parent screen.
- Browser Back returns to the parent path.

## Non-goals

- Native Android App Links / iOS Universal Links.
- Per-screen Open Graph previews.
- Directory filter query strings (`?dept=`).
- URLs for dialogs, calls, auth gates, comments-only, edit-post, export, or debug role.
- Bumping `VERSION` / `pubspec.yaml` in the feature commit.

## Anti-goals

- A shared link that lands on the parent tab with the inner screen closed.
- Pushing a history entry for every photo swipe in the media viewer.
- Exposing admin-only tools to members via the URL.

## Approaches

1. **Path-per-screen on the existing router** (chosen). Extend `AppPaths` the way `/posts/{id}` already works. Tab children (member, conversation, feedback item) stay inside Home. True overlays (profile, insights, compose, album, photo, admin tools) stack like posts and notifications.
2. Query strings (`/?screen=`). `AppPaths.normalize` strips query; harder to copy and ugly.
3. Hash routes (`#/albums/x`). Path strategy is already on.

## Product

Canonical origin: `https://prarobdho95.org`.

| Screen | Path |
|---|---|
| Home | `/` |
| Directory | `/directory` |
| Member | `/directory/{userId}` |
| Member edit | `/directory/{userId}/edit` |
| Messages inbox | `/messages` |
| Conversation | `/messages/{conversationId}` |
| Albums | `/albums` |
| Album | `/albums/{albumId}` |
| Photo | `/albums/{albumId}/media/{mediaId}` |
| Feedback | `/feedback` |
| Feedback item | `/feedback/{id}` |
| Admin inbox | `/admin` |
| Manage members | `/admin/members` |
| Add member | `/admin/members/new` |
| Edit member form | `/admin/members/{userId}` |
| Approvals | `/admin/approvals` |
| Edit Home | `/admin/home` |
| Notices | `/admin/notices` |
| Manage albums | `/admin/albums` |
| Compose notification | `/admin/notifications` |
| Settings | `/admin/settings` |
| Import CSV | `/admin/import` |
| Clear Data | `/admin/clear` |
| Notifications | `/notifications` |
| My Profile | `/profile` |
| Insights | `/insights` |
| Post | `/posts/{id}` |
| Create post | `/compose` |

Aliases (resolve, do not stay in the bar): `/memories` → `/albums`, `/suggestions` → `/feedback`, `/updates` → `/`, `/admin-import` → `/admin/import`, `/clear-data` → `/admin/clear`. `/update-role` keeps working.

Ids in the path are URI-encoded. Conversation id `batch` is `/messages/batch`.

### What the user sees

- Web address bar always matches the table.
- Web header Copy link copies `https://prarobdho95.org` + current path; snackbar `Link copied`.
- Share on a member, album, photo, or post uses the same URL.
- Web Directory still uses the master-detail pane; the selected member is the path.
- Phone web and the mobile app use the same paths; inner screens are full-screen.

### Missing and forbidden

Snackbar then parent path:

- Member hidden or missing: `This member is no longer available.` → `/directory`
- Album unpublished (non-admin) or missing: `This album is no longer available.` → `/albums`
- Photo missing: `This photo is no longer available.` → `/albums/{albumId}` if the album is readable, else `/albums`
- Conversation the visitor is not in: `This conversation is not available.` → `/messages`
- Feedback missing: `This feedback is no longer available.` → `/feedback`
- Post missing: keep `This post is no longer available.` → `/`
- Member without posting access on `/compose` → `/`
- Member on any `/admin…` path → `/`
- `groupAdmin` on an admin-only tool (everything except `/admin` and `/admin/members`) → `/admin`
- Messaging off on `/messages…` → `/`
- `/insights` without group-admin access → `/directory`

### History

- Opening a screen **pushes** a history entry (`AppNavigator.go`).
- Access redirects and photo **swipes** **replace** (`AppNavigator.replace`) so Back skips the bad URL and does not undo each swipe.
- Close / Back on an overlay or selected child goes to its parent in the table (album photo → album → albums; member → directory; admin tool → `/admin`; profile / notifications / insights / compose → the tab that was open).

### Left to the builder

- Exact widget keys for Copy link / Share where a test needs them.
- Whether album detail is a `Page` overlay (like `PostDetailPage`) or a body swap inside the Albums tab, as long as the URL and Back behavior match this spec.

## Constraints

- Reuse `AppRouterDelegate`, path URL strategy, and Firebase Hosting `**` → `index.html`.
- `HomeScreen.path` / `onPathChanged` stay the tab driver.
- Do not add packages.
- Do not bump VERSION / pubspec in this feature.

## Builder calls

- Parse into an `AppLocation` value (new `lib/utils/app_route.dart`) so `AppPaths` stays the string helpers.
- Generalize `PostLinks` origin/copy into `AppLinks`; `PostLinks.shareUrl` keeps working.
- Directory member, conversation, and feedback item are tab-owned. Profile, insights, compose, album, photo, and admin tools are router overlays.
- Export Directory stays a dialog (no path).
- Calls, auth, pending/register, comments, edit-post, and debug role have no new paths.
