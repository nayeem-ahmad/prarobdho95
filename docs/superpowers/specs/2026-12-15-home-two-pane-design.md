# Web Home two-pane layout

**Date:** 2026-12-15  
**Status:** Approved

## Intent

Web Home reads like a Facebook feed: posts in their own column, Home CMS plus a short classmates list sticky on the side. Extra width adds a second post column. Cards hug their content.

## Goals

- Desktop web (`kIsWeb` and width ≥ 900): feed | ~320px side (CMS + classmates).
- Window 900–1399: one post column in the feed pane.
- Window 1400+: two masonry post columns in the feed pane. Never three.
- Phone / web &lt; 900: stacked CMS, heading **Latest from the batch**, then the feed. No side column.
- Classmates: 8 approved directory members, sorted by student ID then name.
- See all opens Directory. Tap a classmate opens `UserDetailScreen`.
- groupAdmin+ get a composer on the desktop feed: **Share an update with the batch…**
- Shrink-wrap `DesktopPostCard` + masonry (no equal-height grid skirts).

## Non-goals

- Birthdays.
- Opening Create Post to all members.
- Feedback, Directory, Notices, or Home CMS types.
- Bumping `VERSION` / `pubspec.yaml`.

## Anti-goals

- Empty feed hiding CMS.
- Three post columns.
- Using full window width for column count while the side pane is visible (count columns from the layout that actually holds posts, keyed so 1400px windows get two columns).

## Product

```
[feed: composer? + posts] | [Welcome / picnic CMS]
                           | [Classmates (8)  See all]
```

- Side stays on desktop even when the feed is empty.
- Mobile heading copy stays `Latest from the batch`.
- Create Post in the header stays; the composer is an extra desktop shortcut for the same action.
