# Feedback title, description, and compact list Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Share takes a title plus optional markdown description, and the Feedback list is compact.

**Architecture:** Keep Firestore `text` as the title. Add optional `description`. A markdown toolbar writes markdown; the list shows a two-line plain preview and expands to `MarkdownBody`. Tighten card layout.

**Tech Stack:** Flutter, Firestore `suggestions`, `flutter_markdown_plus` ^1.0.12.

**Spec:** `docs/superpowers/specs/2026-12-16-feedback-title-description-design.md`

## Global Constraints

- Do not bump VERSION / pubspec version in the feature commit.
- Collection stays `suggestions`. `text` remains the title (rules 1–1000). `description` optional string ≤ 4000.
- `validateText` stays for admin comments.
- `flutter_markdown_plus` ^1.0.12 (not 1.1).
- Empty title copy: `Enter a title`. Title hint: `What should the group consider?` Description hint: `Add details (optional)`.
- User preference: do not commit unless asked; leave commit steps unrun.

## Review Focus

- Old docs with no `description` field list as title-only.
- Unmatched `**` in description does not crash the list or expand view.
- Title of 121 characters is blocked in the Share UI; rules still accept `text` of 1000.
- Description of 4001 characters is blocked in the UI and by rules.
- Admin Mark done, comments, and delete still work on compact cards.

---

### Task 1: Model, validation, and markdown helpers

**Files:**
- Modify: `lib/models/feedback.dart`
- Create: `lib/utils/feedback_markdown.dart`
- Test: `test/feedback_test.dart`

**Interfaces:**
- Produces: `FeedbackItem.description` (`String`, default `''`), `FeedbackItem.hasDescription`, `FeedbackItem.validateTitle`, `FeedbackItem.validateDescription` (max 120 / 4000), `FeedbackItem.titleMaxLength = 120`, `FeedbackItem.descriptionMaxLength = 4000`
- Produces: `FeedbackMarkdown.plainText(String markdown) -> String`, `FeedbackMarkdown.wrap(TextEditingController controller, {required String left, required String right})`, `FeedbackMarkdown.toggleList(TextEditingController controller)`

- [ ] **Step 1: Write the failing tests** in `test/feedback_test.dart`:
  - `missing description reads as empty`
  - `validateTitle rejects empty and over 120`
  - `validateDescription allows empty and rejects over 4000`
  - `plainText strips markdown markers`
  - `wrap inserts markers around the selection`
  - `toggleList prefixes the current line with '- '`
- [ ] **Step 2: Run** `flutter test test/feedback_test.dart`  
  Expected: FAIL — `description` / `validateTitle` / `FeedbackMarkdown` missing
- [ ] **Step 3: Implement** `description` on `FeedbackItem` (constructor, `fromMap`, `toMap`), validators, and `FeedbackMarkdown` helpers
- [ ] **Step 4: Run** `flutter test test/feedback_test.dart`  
  Expected: PASS
- [ ] **Step 5: Commit** — skip unless the user asks

### Task 2: Service create writes description; rules allow it

**Files:**
- Modify: `lib/services/feedback_service.dart`
- Modify: `firestore.rules` (`match /suggestions/{suggestionId}` create)
- Test: `test/firestore.rules.test.mjs`

**Interfaces:**
- Consumes: `FeedbackItem.validateTitle`, `FeedbackItem.validateDescription`, `descriptionMaxLength`
- Produces: `FeedbackService.create({required String text, String description = '', required FeedbackType type, required String authorUid, required String authorName})`

- [ ] **Step 1: Write failing rules tests:**
  - `approved member can create suggestion with description` (sample with `description: 'Need it before reunion'`)
  - `description over 4000 is rejected`
  - existing create without `description` still succeeds
- [ ] **Step 2: Run** `firebase emulators:exec --only firestore "/opt/homebrew/bin/node --test test/firestore.rules.test.mjs"`  
  Expected: FAIL on overlong description still allowed (or missing assertion)
- [ ] **Step 3: Update create rules** so `description` if present is a string of size ≤ 4000. Update `FeedbackService.create` to validate title+description and write `description`
- [ ] **Step 4: Re-run rules tests**  
  Expected: PASS
- [ ] **Step 5: Commit** — skip unless the user asks

### Task 3: Share dialog title, description, and markdown toolbar

**Files:**
- Create: `lib/widgets/markdown_composer.dart`
- Modify: `lib/screens/feedback_screen.dart` (`onShare`, `_ShareFeedbackDialog`)
- Test: `test/feedback_screen_test.dart`

**Interfaces:**
- Consumes: validators and `FeedbackMarkdown.wrap` / `toggleList`
- Produces: `onShare: Future<void> Function(FeedbackType type, String text, String description)?`
- Produces: `MarkdownComposer({required TextEditingController controller, String? hint, int maxLength = 4000, bool enabled = true, String? errorText, int minLines = 4})` with keys `feedback-description-field`, `markdown-bold`, `markdown-italic`, `markdown-list`, `markdown-link`

- [ ] **Step 1: Write failing widget tests:**
  - Share shows Title and Description; Submit with empty title shows `Enter a title` and does not call `onShare`
  - Submit sends trimmed title and description
  - Description may be empty
  - Bold toolbar wraps selected description text with `**`
- [ ] **Step 2: Run** `flutter test test/feedback_screen_test.dart`  
  Expected: FAIL
- [ ] **Step 3: Implement** `MarkdownComposer` and update `_ShareFeedbackDialog` (title field key `feedback-title-field`, maxLength 120). Link button wraps `[text](https://)` and selects `https://`
- [ ] **Step 4: Run** `flutter test test/feedback_screen_test.dart`  
  Expected: PASS
- [ ] **Step 5: Commit** — skip unless the user asks

### Task 4: Compact list with description preview and expand

**Files:**
- Modify: `lib/screens/feedback_screen.dart` (`_scaffold` list metrics, `_FeedbackCard`)
- Modify: `pubspec.yaml` (add `flutter_markdown_plus: ^1.0.12` only; do not change `version`)
- Test: `test/feedback_screen_test.dart`

**Interfaces:**
- Consumes: `item.description`, `FeedbackMarkdown.plainText`, `MarkdownBody` from `flutter_markdown_plus`
- Produces: list padding `EdgeInsets.fromLTRB(12, 8, 12, 8)`, separator `6`, card padding `EdgeInsets.fromLTRB(10, 8, 10, 8)`, title `titleSmall` maxLines 2, upvote in the title row, description preview key `feedback-description-${id}` maxLines 2, expand shows markdown key `feedback-description-md-${id}`

- [ ] **Step 1: Write failing widget tests:**
  - Card shows title and two-line plain preview (markdown `**bold** donor filter` preview contains `bold donor filter` and not `**`)
  - Tapping the preview reveals rendered markdown (`find.byKey(Key('feedback-description-md-s1'))`)
  - Upvote tooltip and title share a horizontal band (`getRect` tops within 20px)
  - Admin Mark done and comments still appear
- [ ] **Step 2: Run** `flutter test test/feedback_screen_test.dart`  
  Expected: FAIL
- [ ] **Step 3: Add dependency, compact the card, preview + expand**
- [ ] **Step 4: Run** `flutter test test/feedback_screen_test.dart` then `flutter test`  
  Expected: PASS (full suite)
- [ ] **Step 5: Commit** — skip unless the user asks
