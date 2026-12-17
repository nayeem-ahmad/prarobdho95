# Feedback vote limit

**Date:** 2026-12-17  
**Status:** Approved

## Intent

Stop one member from upvoting every Feedback item. Each person holds a small number of live votes at a time. Admins set that number in Settings.

## Goals

- Default **3** concurrent upvotes per member.
- Admin/superAdmin change the limit on the existing Settings screen (`siteContent/settings`).
- Feedback shows how many of the member’s votes are in use.
- A 4th upvote is blocked until they unvote something else.
- Firestore enforces the cap so a crafted write cannot bypass the UI.

## Non-goals

- Monthly or lifetime vote allowances.
- Hiding vote counts.
- Changing ranking (still open first, then vote count, then newest).
- Stopping people from upvoting their own items.
- A different cap for admins.
- Bumping `VERSION` / `pubspec.yaml`.

## Anti-goals

- Auto-removing existing upvotes when the cap lands or when an admin lowers it.
- `0` meaning unlimited (the point of this change is a cap).

## Approaches

1. **Concurrent live votes, Settings number** (chosen). Scarce, reversible, matches a suggestion-box “dot vote.”
2. Monthly allowance. Stronger scarcity; worse when someone changes their mind.
3. Unlimited votes, hide or ignore counts. Removes the popularity race and the signal.

## Product

```
Admin → Settings

… existing switches …

Feedback votes per member     3     (1–10)

Feedback list header
  2 of 3 votes used
```

- Missing `feedbackVoteLimit` (or missing settings doc) = **3**.
- Clamp **1–10**.
- Budget counts **open** items this member currently upvotes. Votes on **Done** stay on the card for ranking history; they no longer use a slot.
- Members already over the cap keep those votes. They cannot add another until they unvote down under the limit. Header can read `5 of 3 votes used`.
- Blocked tap: snackbar `You've used your 3 votes. Remove one to vote for this.`
- Unvote always allowed.

## Data

`siteContent/settings.feedbackVoteLimit` number.

`users/{uid}.feedbackUpvoteIds` string array of open suggestion ids this member currently upvotes.

Upvote / unvote is one transaction: `suggestions/{id}.upvotedBy` (own uid only) and the matching add/remove on `feedbackUpvoteIds`. Size after an add must be `<= feedbackVoteLimit`.

Mark Done / delete: drop that id from each voter’s `feedbackUpvoteIds`. Leave `upvotedBy` on a Done item.

## Left to the builder

Widget details, exact helper names, and how rules use `getAfter()` on the user doc plus `siteContent/settings`.
