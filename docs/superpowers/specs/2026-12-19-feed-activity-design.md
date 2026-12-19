# Home feed auto activity updates

**Date:** 2026-12-19  
**Status:** Approved

## Intent

Put lightweight, auto-generated activity cards on Home so the portal feels alive and members have a reason to say hi, while admins can tune volume from Settings without a redeploy.

## Goals

- Four independently toggleable events: new member joined, first profile photo, meaningful profile update, member-count milestones.
- Compact activity cards in the existing Home feed (same `posts` pagination).
- Members can like/comment; joined cards use a “Say hi” like.
- Optional grouping of joins in a time window; 24h cooldown on profile-update cards.
- No backfill of historical sign-ups or edits.
- No phone, email, or other private fields in card text.
- Admins can hide or delete any activity card from the feed.
- Settings live on `siteContent/settings` and apply immediately.

## Non-goals

- Cloud Functions / Blaze (Spark cannot run them).
- A separate feed collection or a change to page size / sort.
- Backfilling existing members.
- Activity for CSV bulk import.
- Push/FCM for activity cards.
- Bumping `VERSION` / `pubspec.yaml`.

## Anti-goals

- Activity cards that look like full member posts.
- A profile save of phone/hall/polo creating a feed card.
- Duplicate cards when a write retries.
- Pending (unapproved) members appearing on the feed.

## Approaches

1. **Cloud Functions on user writes.** True server-side. Needs Blaze. Rejected for Spark.
2. **Client writes into `posts` with `postType: member_activity`** (chosen). Deterministic doc IDs for idempotency; Firestore rules allow only safe activity creates; grouping uses a window-bucket doc. Same Home query.
3. **A new `feedActivity` collection merged at read time.** Extra query and pagination work. Rejected.

## Product

New member cards fire when an admin **approves** a member (or adds an approved member in Manage Members). Pending sign-up stays off the feed.

```
Admin → Settings → Feed activity

Auto activity updates              [on]
New member joined                  [on]
  Delivery                         Immediate / Grouped
  Group window (hours)             24
Profile photo added                [on]
  Also on photo update             [off]
Profile updated                    [off]
  Cooldown (hours)                 24
Member milestones                  [off]
  Total members every              10
  Department members every         5
```

Copy:

- Joined: `Welcome [Name] ([Department]) to Prarobdho 95!` (omit ` ([Department])` when empty).
- Grouped (2): `Welcome [Name 1] and [Name 2] who joined today!`
- Grouped (3+): `Welcome [Name 1], [Name 2], and N others who joined today!`
- Photo: `[Name] added a profile photo.`
- Updated: `[Name] updated their profile.`
- Total milestone: `Prarobdho 95 just reached N members!`
- Dept milestone: `[Dept] just crossed N members on the portal!`

If `displayName` is empty, looks like an email, or looks like a phone, use `A member`.

Meaningful profile fields: `professionalDetails`, `profession`, `company`, `country`, `currentDistrict`. Photo-only or phone/hall/polo-only saves do not emit an updated card.

## Data

Activity items are `posts` documents:

- `authorUid: system`, `authorName: Prarobdho 95`, `postType: member_activity`
- `activityType`: `joined` | `photo` | `updated` | `milestone`
- `linkedMemberUid`, `taggedMembers`, `hidden` (missing = visible)
- Deterministic IDs: `activity_joined_{uid}`, `activity_joined_group_{bucket}`, `activity_photo_{uid}`, `activity_photo_{uid}_{bucket}`, `activity_updated_{uid}_{bucket}`, `activity_milestone_total_{n}`, `activity_milestone_{dept}_{n}`

`siteContent/stats`: `approvedMemberCount`, `departmentCounts.{DEPT}` — incremented on approve / admin-add.

Missing settings: master/joined/photo **on**; profile-updated, photo-on-update, milestones, grouping **off**. Cooldown 24h, group window 24h, total step 10, dept step 5.

## Rules

Approved members may create `member_activity` photo/updated cards for themselves when the matching setting is on. Admins may create joined/milestone (and photo/updated for anyone). Members may like (`likedBy`) and increment `commentsCount` on live posts. Admins may hide or delete activity cards. `authorUid` remains `system` (not the signed-in uid).

## Left to the builder

Widget padding, exact Settings keys, and how `FeedActivityService` reads settings before each write.
