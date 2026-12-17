# Feedback Vote Limit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Cap each member at 3 concurrent open Feedback upvotes, with the number set in Admin Settings.

**Architecture:** `AppSettings.feedbackVoteLimit` on `siteContent/settings` (default 3, clamp 1–10). Pure helpers on `FeedbackItem` count a member’s open upvotes from the list already on screen. Upvote/unvote writes `suggestions/{id}.upvotedBy` and `users/{uid}.feedbackUpvoteIds` in one batch. Firestore rules read the same settings doc. Mark Done / delete drop that id from each voter’s array.

**Tech Stack:** Flutter, Firestore, existing AppSettings form and `firestore.rules` tests. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-17-feedback-vote-limit-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Missing `feedbackVoteLimit` (or missing settings doc) = 3.
- Clamp 1–10. Not 0 = unlimited.
- Budget counts **open** items only. Done keeps `upvotedBy` on the card and frees the slot.
- Members already over the cap keep those votes; they cannot add until they unvote under the limit.
- Same cap for admins. Own items can still be upvoted.
- Snackbar copy: `You've used your 3 votes. Remove one to vote for this.` (the number is the live limit).
- Header copy: `2 of 3 votes used`.

## Review Focus

- A 4th open upvote is denied even when `feedbackUpvoteIds` is missing on the user (batch must write the full current open-id list).
- Unvote still works when the member is already over the cap (5 → 4).
- Mark Done on an item with voters removes that id from each voter’s `feedbackUpvoteIds` and leaves `upvotedBy` on the card.
- Admin lowering the limit from 5 to 3 does not strip votes; new adds fail until under the new limit.
- Old clients that write only `upvotedBy` cannot add a vote after rules deploy — ship rules with the app.

---

### Task 1: Settings field

**Files:**
- Modify: `lib/models/app_settings.dart`
- Modify: `lib/widgets/app_settings_form.dart`
- Test: `test/app_settings_test.dart`
- Test: `test/app_settings_form_test.dart`

**Interfaces:**
- Produces: `AppSettings.feedbackVoteLimit` int, default `3`. `minFeedbackVoteLimit = 1`, `maxFeedbackVoteLimit = 10`. `fromMap` uses `_readInt(data?['feedbackVoteLimit'], 3)` then clamp 1–10. `toMap` / `copyWith` / `==` / `hashCode` include it. Form number field key `settings-feedback-vote-limit`, label `Feedback votes per member`, saved with the other fields.

- [ ] **Step 1: Write failing tests** — empty map `feedbackVoteLimit == 3`; `{feedbackVoteLimit: 5}` round-trips; `0` clamps to 1, `99` clamps to 10; form shows the label; save includes `feedbackVoteLimit` from the field (change 3 → 4 and save).
- [ ] **Step 2: Run** `flutter test test/app_settings_test.dart test/app_settings_form_test.dart` — Expected: FAIL (missing field).
- [ ] **Step 3: Implement** model + form field (digits-only, same `_numberField` helper).
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: Vote-budget helpers

**Files:**
- Modify: `lib/models/feedback.dart`
- Test: `test/feedback_test.dart`

**Interfaces:**
- Consumes: `FeedbackItem.isOpen`, `isUpvotedBy`.
- Produces: `FeedbackItem.openUpvoteIds(String uid, Iterable<FeedbackItem> items) → List<String>` (open items this uid upvoted, list order). `canAddUpvote({required String uid, required String feedbackId, required Iterable<FeedbackItem> items, required int limit}) → bool` — true when already upvoted (unvote) or when the item is open, not yet voted, and `openUpvoteIds.length < limit`. False for a new vote on Done or when at/over the cap. `votesUsedLabel({required int used, required int limit})` → `$used of $limit votes used`. `voteLimitReachedMessage(int limit)` → `You've used your $limit votes. Remove one to vote for this.`

- [ ] **Step 1: Write failing tests** — 2 open + 1 done voted by u1 → ids of the two open; can add a third when limit 3; cannot add a fourth; can unvote when at cap; cannot add on Done; labels as specified.
- [ ] **Step 2: Run** `flutter test test/feedback_test.dart` — Expected: FAIL (missing helpers).
- [ ] **Step 3: Implement** the four helpers on `FeedbackItem`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Feedback screen

**Files:**
- Modify: `lib/screens/feedback_screen.dart`
- Test: `test/feedback_screen_test.dart`

**Interfaces:**
- Consumes: Task 2 helpers; `AppSettings.feedbackVoteLimit` on the live path via `AppSettingsService.watch()`.
- Produces: `FeedbackScreen({int? voteLimit})`. Injected tests use `voteLimit` (default 3). AppBar/embedded header shows `votesUsedLabel`. At-cap new upvote does not call `onToggleUpvote` and shows the snackbar. Unvote at cap still calls through. Over-cap header `5 of 3 votes used`.

- [ ] **Step 1: Write failing widget tests** — 2 of 3 header; at-cap tap does not call `onToggleUpvote` and finds the snackbar text; unvote at cap calls through; 5 of 3 header.
- [ ] **Step 2: Run** `flutter test test/feedback_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** header, cap check before `_toggleUpvote`, snackbar. Live (non-injected) path wraps list in `StreamBuilder<AppSettings>`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 4: Service batch + Firestore rules

**Files:**
- Modify: `lib/services/feedback_service.dart`
- Modify: `firestore.rules`
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Consumes: Task 2 messages; `users/{uid}.feedbackUpvoteIds` string array; `siteContent/settings.feedbackVoteLimit`.
- Produces: `FeedbackService.toggleUpvote({required String feedbackId, required String uid, required List<String> currentOpenIds, required int voteLimit})` — if adding and `currentOpenIds.length >= voteLimit`, throw `voteLimitReachedMessage(voteLimit)`; else one batch: suggestion `arrayUnion`/`arrayRemove` own uid, user `feedbackUpvoteIds` set to the next open-id list. `markDone` / `delete` also `arrayRemove` that id from each uid in `upvotedBy`. Rules helper `feedbackVoteLimit()` missing/doc missing → 3, else clamp 1–10. Member suggestion update: only own uid added or removed in `upvotedBy`. Add also requires `getAfter(users/uid).feedbackUpvoteIds` contains this id and `size() <= feedbackVoteLimit()`. Remove requires that id absent after. User owner writes may shrink `feedbackUpvoteIds` even when still over the cap; they may not grow it past the limit.

- [ ] **Step 1: Write failing rules tests** — batch add own uid + write `[vote1]` succeeds; 4th add with three ids already fails; add without updating the user array fails; add someone else’s uid fails; unvote batch from 4 ids down to 3 succeeds; missing settings doc still allows a first vote (limit 3). Update existing `member can upvote only their own uid` test to the legal batch (otherwise it starts failing for the right reason).
- [ ] **Step 2: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"` — Expected: FAIL on the new cases.
- [ ] **Step 3: Implement** rules helpers + suggestion/user constraints; service batch + markDone/delete cleanup. Live `_toggleUpvote` passes `openUpvoteIds` and `voteLimit`.
- [ ] **Step 4: Re-run rules tests and** `flutter test test/feedback_test.dart test/feedback_screen_test.dart test/app_settings_test.dart test/app_settings_form_test.dart` — Expected: PASS.
