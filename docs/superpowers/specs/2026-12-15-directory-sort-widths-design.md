# Directory column sort and widths

**Date:** 2026-12-15  
**Status:** Approved

## Intent

On the web Directory table, members sort the list by clicking a column header and drag column edges to set widths. Sort and widths are remembered on this browser/device, like column visibility.

## Goals

- Click a data-column header to sort by that column.
- First click on a column is A→Z; a second click on the same column is Z→A.
- Empty cells (`-`) always sort last.
- Default sort remains student ID ascending.
- Drag the right edge of a header to set that column’s pixel width, not below its `minWidth`.
- Remember sort column, direction, and widths in SharedPreferences.
- Mobile Directory stays a contact list (no column headers or resize).

## Non-goals

- No column reorder.
- No reset-to-defaults control.
- No server-side sort.
- Actions column is not sortable and not resizable.
- Do not bump `VERSION` / `pubspec.yaml`.

## Anti-goals

- Losing remembered widths or sort after a refresh.
- A resize that can shrink a column below its label/avatar `minWidth`.
- Sorting the Actions column.

## Constraints

- Flutter web table: `DirectoryWebTable`, columns in `DirectoryColumns`, prefs in `DirectoryColumnPrefs`.
- Persistence is local (`shared_preferences`), per browser/device, not Firestore.
- Existing visibility key `directory_visible_columns` is unchanged.
- Hidden-column widths stay stored so showing the column again restores the width.

## Approaches

1. **Click headers + drag dividers, persist locally** (chosen). Matches the existing column-visibility prefs and a spreadsheet table.
2. **Sort dropdown + flex-only resize.** Weaker: extra chrome, and flex drag does not remember a pixel width.
3. **DataTable / PaginatedDataTable.** Would replace the current table and call actions; rejected.

## Product

Headers are clickable. The active column shows a small up or down arrow.

```
ID ▲ | Name    | Dept | ... | Actions
950101 | Nayeem | CSE  | ... |
```

Resize: pointer on the right edge of a header becomes a column-resize cursor; drag sets that column’s width. Other columns without a stored width still flex to fill leftover space. The table still scrolls horizontally when the sum of widths exceeds the viewport.

Remembered keys live next to visibility in `DirectoryColumnPrefs`.
