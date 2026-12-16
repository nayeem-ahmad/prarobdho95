# Feedback title, description, and compact list

**Date:** 2026-12-16  
**Status:** Approved

## Intent

Members share feedback with a short title and an optional rich-text description. The list is dense enough to scan.

## Goals

- Share: current box becomes a required **title**. Optional **description** sits under it.
- Description is edited as markdown with a small B / I / list / link toolbar.
- Feedback list is compact: less padding, title + votes on one row, description clamped to two lines.
- Existing items stay valid: `text` is the title; missing `description` reads as empty.
- Admin inbox continues to show `text` as the title.

## Non-goals

- Editing feedback after submit.
- Images, tables, or HTML in descriptions.
- Tappable links opening a browser (`url_launcher` is not in the app).
- Changing comment validation.
- Bumping `VERSION` / `pubspec.yaml` version numbers in the feature commit.

## Anti-goals

- A HTML or Quill editor.
- Long descriptions expanding the list by default.
- Breaking old `suggestions` documents that have only `text`.

## Approaches

1. **Markdown toolbar + `flutter_markdown_plus` render** (chosen). Works on web and the app. Old plain text is valid markdown.
2. HTML WYSIWYG. Extra dependency, XSS risk, worse for existing items.
3. flutter_quill Delta JSON. New storage shape; existing `text` would not round-trip.

## Product

- Share dialog: Type, Title (required, max 120), Description (optional, max 4000, markdown toolbar).
- Empty title copy: `Enter a title`. Overlong title: `Keep the title under 120 characters`. Overlong description: `Keep the description under 4000 characters`.
- Title hint: `What should the group consider?` Description hint: `Add details (optional)`.
- List card: compact upvote to the left of the title; type chip and author on the next line; description as a two-line plain-text preview; tap preview to expand rendered markdown. Comments stay visible and tighter.
- Firestore collection stays `suggestions`. Field `text` remains the title (rules still 1–1000 so old clients work). New field `description` is an optional string ≤ 4000. New creates always write `description` (empty string if unused).
- Members still may change only `upvotedBy` on update.

## Constraints

- `flutter_markdown_plus` `^1.0.12` (stable; 1.1 needs a newer Flutter than this app).
- `validateText` stays for admin comments (1000 chars, `Enter your feedback`).
- Do not bump VERSION / pubspec version.

## Builder calls

- Title UI max 120; rules keep `text` ≤ 1000.
- Description optional.
- Compact metrics: list padding 12×8, gap 6, card padding 10×8, title `titleSmall`.
- Link toolbar wraps `[text](https://)` and places the cursor in the URL.
