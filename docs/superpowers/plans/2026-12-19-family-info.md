# Family Info Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking. Skip per-task git commits (user forbids commits unless asked).

**Goal:** Let admins record spouse and children’s names for a classmate, private by default, with switches to show the member and the batch.

**Architecture:** Pure `FamilyInfo` / `FamilyAccess` decide parse, caps, and who can read or edit. `FamilyCard` renders the section. `FamilyService` reads and writes `family/{uid}`. Profile, user detail, and member form embed the card. Firestore rules keep the collection off the public user doc.

**Tech Stack:** Flutter, Firestore, existing profile screens, `firestore.rules` tests. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-19-family-info-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Work on `main`. Skip isolated worktrees.
- Family lives in `family/{uid}`, never on `users/{uid}`.
- Both visibility flags default false.
- `isAdmin()` is admin or superAdmin only; groupAdmin has no extra family access.
- No Directory columns, Insights, CSV, or feed-activity for family.

## Review Focus

- A member get of `family/{other}` fails when `visibleToFriends` is false even if they already loaded that user doc.
- Owner update that also sets `visibleToFriends: true` fails.
- Missing family doc: admin still sees the Family card; a classmate does not.
- Empty child rows are not stored.
- Family save does not call `FeedActivityService`.

---

### Task 1: FamilyInfo + FamilyAccess

**Files:**
- Create: `lib/models/family_info.dart`
- Test: `test/family_info_test.dart`

**Interfaces:**
- Produces: `FamilyInfo` with `uid`, `spouseName`, `childrenNames`, `visibleToSelf`, `visibleToFriends`. Caps `spouseMaxLength` 80, `childNameMaxLength` 80, `maxChildren` 12, `collection` `'family'`. `fromMap` / `toMap` / `copyWith` / `sanitizeChildren`. Missing map → empty names, both flags false. `isEmpty` when spouse and children are blank. `FamilyAccess.canRead({isAdmin, isOwner, exists, visibleToSelf, visibleToFriends})`. `canEditDetails` (admin, or owner with exists and visibleToSelf). `canEditVisibility` (admin only).

- [ ] **Step 1: Write failing tests** in `test/family_info_test.dart`.
- [ ] **Step 2: Run** `flutter test test/family_info_test.dart` — Expected: FAIL (library missing).
- [ ] **Step 3: Implement** `lib/models/family_info.dart`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: FamilyCard

**Files:**
- Create: `lib/widgets/family_card.dart`
- Test: `test/family_card_test.dart`

**Interfaces:**
- Produces: `FamilyCard({required FamilyInfo family, required ValueChanged<FamilyInfo> onChanged, bool editing, bool showVisibility, bool enabled})`. Key `family-card`. Title `Family`. Spouse key `family-spouse`, label `Spouse / partner name`. Child `i` key `family-child-{i}`. Add `family-add-child` / `Add child`. Remove `family-remove-child-{i}`. Empty view copy `No family info recorded`. Switches `family-visible-to-self` (`Show to this member`) and `family-visible-to-friends` (`Show to classmates`) only when `showVisibility`.

- [ ] **Step 1: Write failing widget tests.**
- [ ] **Step 2: Run** `flutter test test/family_card_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** `FamilyCard`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Firestore rules

**Files:**
- Modify: `firestore.rules`
- Modify: `test/firestore.rules.test.mjs`

**Interfaces:**
- Produces: `match /family/{userId}` get if admin, or owner with `visibleToSelf`, or approved with `visibleToFriends`. List if admin. Create/delete if admin. Update if admin, or owner with `visibleToSelf` staying true and flags unchanged. Writes require `spouseName` string ≤ 80, `childrenNames` list ≤ 12, both bools.

- [ ] **Step 1: Write failing rules tests** (admin CRUD; member denied default; owner read/update when self-on; owner cannot flip flags; classmate read when friends-on; list member-denied; pending denied; groupAdmin denied).
- [ ] **Step 2: Run** emulator tests — Expected: FAIL on missing match.
- [ ] **Step 3: Add rules.**
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 4: FamilyService + screens

**Files:**
- Create: `lib/services/family_service.dart`
- Modify: `lib/screens/user_detail_screen.dart`
- Modify: `lib/screens/profile_screen.dart`
- Modify: `lib/screens/member_form_screen.dart`
- Test: `test/member_form_hall_test.dart` (Family section on the form)

**Interfaces:**
- Produces: `FamilyService.get(uid)`, `watch(uid)`, `save({uid, family, updatedBy})`. Screens load family by uid; show `FamilyCard` when `FamilyAccess.canRead`; `showVisibility` when admin; editing follows the screen’s edit mode and `canEditDetails`. Save writes family with the profile save. `MemberFormScreen.initialFamily` skips Firestore in tests.

- [ ] **Step 1: Failing test** — member form shows Family, spouse field, and both switches.
- [ ] **Step 2: Run** `flutter test test/member_form_hall_test.dart` — Expected: FAIL (no Family section).
- [ ] **Step 3: Implement service and wire the three screens.**
- [ ] **Step 4: Re-run member form + family tests** — Expected: PASS.
