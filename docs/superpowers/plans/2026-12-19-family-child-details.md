# Family Child Details Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, this session). Steps use checkbox (`- [ ]`) syntax for tracking. Skip per-task git commits (user forbids commits unless asked).

**Goal:** Add optional gender and year of birth on each Family child, with a rough age on the view line.

**Architecture:** `FamilyChild` holds name, gender, and birth year. `FamilyInfo.children` replaces the string list. `FamilyCard` edits those fields. Firestore `validFamily` accepts a `children` list of maps. Old `childrenNames` docs still parse.

**Tech Stack:** Flutter, Firestore, existing Family card and rules tests. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-19-family-child-details-design.md`

## Global Constraints

- Do not bump `VERSION` / `pubspec.yaml`.
- Do not commit unless asked.
- Work on `main`. Skip isolated worktrees.
- Gender and year are optional. Name is enough to keep a row.
- Visibility and admin-only Family card stay as shipped.
- No Directory, Insights, CSV, or feed-activity.

## Review Focus

- A v0.27 doc with only `childrenNames` still shows those names.
- `toMap` does not write `childrenNames`.
- Gender other than `son` / `daughter` is stored as blank.
- Birth year outside 1980–2100 is dropped.
- View line omits blank gender and missing year (`Amina` only).

---

### Task 1: FamilyChild + FamilyInfo.children

**Files:**
- Modify: `lib/models/family_info.dart`
- Modify: `test/family_info_test.dart`

**Interfaces:**
- Produces: `FamilyChild({name, gender, birthYear})` with `son` / `daughter` / `''`, `minBirthYear` 1980, `maxBirthYear` 2100, `ageIn(int nowYear)`, `displayLine({required int nowYear})`, `fromMap` / `toMap` / `copyWith`. `FamilyInfo.children` is `List<FamilyChild>`. `fromMap` reads `children` or falls back to `childrenNames`. `toMap` writes `children`. `sanitizeChildren` still cleans a name list for the fallback. Blank-name children are dropped on sanitize.

- [ ] **Step 1: Write failing tests** for `FamilyChild.ageIn`, `displayLine`, `fromMap` of `children`, `childrenNames` fallback, `toMap` shape, and gender/year sanitizing.
- [ ] **Step 2: Run** `flutter test test/family_info_test.dart` — Expected: FAIL (missing `FamilyChild` / `children`).
- [ ] **Step 3: Implement** `FamilyChild` and switch `FamilyInfo` to `children`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 2: FamilyCard child gender and year

**Files:**
- Modify: `lib/widgets/family_card.dart`
- Modify: `test/family_card_test.dart`

**Interfaces:**
- Produces: edit row keys `family-child-{i}`, `family-child-gender-{i}`, `family-child-year-{i}`. Labels `Gender`, `Year of birth`. Dropdown values blank / Son / Daughter. Add child emits `FamilyChild()`. View uses `displayLine(nowYear: DateTime.now().year)`.

- [ ] **Step 1: Write failing widget tests** (view line with gender and ~age; editing shows gender and year keys; add child emits empty `FamilyChild`).
- [ ] **Step 2: Run** `flutter test test/family_card_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the extra fields on `FamilyCard`.
- [ ] **Step 4: Re-run** — Expected: PASS.

### Task 3: Firestore rules for children maps

**Files:**
- Modify: `firestore.rules`
- Modify: `test/firestore.rules.test.mjs`

**Interfaces:**
- Produces: `validFamily` requires `children` list ≤ 12. Each item is a map with `name` string ≤ 80, `gender` `''`|`son`|`daughter`, optional `birthYear` int 1980–2100. `sampleFamily` writes `children`.

- [ ] **Step 1: Write failing rules tests** (valid child map succeeds; 13 children fail; bad gender fails; year 1979 fails).
- [ ] **Step 2: Run** emulator tests — Expected: FAIL on `childrenNames` rule.
- [ ] **Step 3: Update** `validFamily` / `validChild`.
- [ ] **Step 4: Re-run** — Expected: PASS.
