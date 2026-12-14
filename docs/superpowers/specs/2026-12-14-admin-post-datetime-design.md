# Admin post date/time and scheduling

**Date:** 2026-12-14  
**Status:** Approved

## Intent

Admins (admin and superAdmin) set the date and time of any Updates post. A past or current time is the post’s place in the feed (backdating historical alumni posts). A future time schedules it: members only see it once that time arrives.

## Goals

- Admin and superAdmin can set date and time on create, and on any existing post (including others’ posts and bot/system posts).
- One control: past/now = live, ordered by that time; future = scheduled, hidden from members until then.
- Members never see or open a scheduled post.
- Admins see scheduled posts in a Scheduled block at the top of Updates, with when each goes live.
- After the scheduled time, the next feed load/refresh shows the post in the live list.
- Group admins keep today’s create/edit-own-post behavior, with no date control.

## Non-goals

- No Cloud Function publisher and no delayed tag notifications.
- No separate `publishedAt` or `status` field.
- Group admins do not set dates.
- Admins do not gain delete-others in this change.
- Unused screens (`WhatsNewScreen`, `HomeDashboardScreen`) stay unused.

## Anti-goals

- A future-dated post appearing at the top of the member feed.
- Members fetching a scheduled post by id.
- Tag notifications firing for a post nobody can open yet.

## Constraints

- Flutter app; date + time pickers (`showDatePicker` then `showTimePicker`); device local time stored as Firestore `Timestamp`.
- Feed already sorts on `posts.createdAt` descending (`PostService.getPaginatedPosts`, page size 10).
- Roles: `RoleService.isAdmin()` is `admin` or `superAdmin`. Create Post remains groupAdmin+.
- Firebase project `prarobdho-95` is on Spark; no new scheduled functions.
- Existing posts have only `createdAt`; no migration.

## Approaches

1. **One field, `createdAt`** (chosen). Picker writes `createdAt`. Member queries `createdAt ≤ now`. Admins also query `createdAt > now` for the Scheduled block. Rules hide future posts from non-admins. Tag notifications skipped when `createdAt` is in the future.
2. **`publishedAt` plus a publish job.** Clearer audit of real write time and delayed notifies. Extra field, backfill, and Blaze for scheduled functions. Rejected.
3. **Overload `createdAt` but still show future posts to everyone.** Rejected: that is not scheduling.

## Product

### Who

| Role | Date/time picker | See scheduled | Edit any post’s date |
|------|------------------|---------------|----------------------|
| member | no | no | no |
| groupAdmin | no | no | no (own post text only, as today) |
| admin, superAdmin | yes | yes | yes |

### Create and Edit (admin)

A **Post date & time** row, defaulting to now on create and to the post’s `createdAt` on edit. Tap opens a date picker (1990 through current year + 5), then a time picker. Saving writes that local datetime as `createdAt`.

If the chosen time is in the future, helper text: `Scheduled — this post will appear then.`

Admins see **Edit** on every post’s ⋮ menu (Updates cards, comments screen). Authors still see Edit/Delete on their own posts. Delete stays author-only.

Setting a live post’s time into the future moves it to Scheduled and hides it from members. Setting a scheduled post’s time to now or the past publishes it on save.

### Updates feed

**Members and group admins:** live posts only (`createdAt ≤ now`), newest first, same pagination.

**Admins:**

```
SCHEDULED
Reunion dinner photos · Goes live 20 Dec, 9:00 AM
---
(live feed)
```

Scheduled list is soonest-first. Live cards still use `getTimeAgo()`. After create/edit/delete, reload both lists.

### Notifications

`PostService.createPost` sends tag notifications only when `createdAt` is not in the future. Scheduled posts do not notify later on their own.

## Data and rules

- Field remains `createdAt`. No new fields.
- `PostService.createPost` / `updatePost` take optional `DateTime? createdAt`. Default on create is now; omit on update leaves it unchanged.
- Live list: `createdAt ≤ now`, `orderBy createdAt desc`.
- Scheduled list (admin): `createdAt > now`, `orderBy createdAt asc`.
- `Post.isScheduled` is `createdAt.isAfter(DateTime.now())`.

Firestore `match /posts/{postId}`:

- Read: authenticated, and (`createdAt ≤ request.time` or `isAdmin()`).
- Create: groupAdmin+ and `authorUid == auth.uid`, and (`createdAt ≤ request.time` or `isAdmin()`).
- Update: `isAdmin()`, or author with `createdAt` unchanged, or likedBy-only.
- Delete: author only, unchanged.

Member list queries must include `createdAt ≤ now` or they fail the rules.

## Left to the builder

- Exact widget for the date/time row and whether it is shared between create and edit.
- How Updates loads admin role and passes it into cards / comments.
- Cap on the scheduled query (a modest `limit` is enough).
- Tests: `Post.isScheduled`; rules for member vs admin read of a future post, author cannot change `createdAt`, groupAdmin cannot create a future post, admin can.
