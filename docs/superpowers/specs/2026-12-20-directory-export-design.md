# Directory export

**Date:** 2026-12-20  
**Status:** Approved (yolo)

## Intent

Admin and superAdmin download the alumni directory as a spreadsheet they can open in Excel or Google Sheets.

## Goals

- Admin chip **Export Directory** on web Admin and the matching square button on mobile Admin.
- Formats: **CSV** (UTF-8 with BOM) and **Excel** (SpreadsheetML `.xls`). Both open in Excel.
- Rows are the same people Directory shows: approved members. Skip merged CSV duplicates (`mergedToUid` set).
- Full profile columns useful in a roster, not only the visible Directory table columns.
- Empty cells stay empty. Commas, quotes, and Bengali names round-trip.

## Non-goals

- groupAdmin export.
- Family records (`family/{uid}` stays off CSV).
- True Office Open XML `.xlsx` (needs a zip library).
- Exporting the current Directory filter/search view.
- Bumping `VERSION` / `pubspec.yaml`.

## Anti-goals

- Members seeing or triggering export.
- Pending or rejected profiles in the file.
- Duplicate Google + CSV rows for the same classmate.

## Constraints

- Flutter web + Android. Web downloads; mobile uses the share sheet.
- Reuse `csv` (already in pubspec). No new packages.
- `RoleService.isAdmin` (admin or superAdmin). Same gate as Settings.
- Do not commit unless asked.

## Approaches

1. **Admin chip + client CSV/Excel builder** (chosen). One tap, format dialog, download the approved directory.
2. Directory toolbar download of the filtered view. More discoverable; mixes member UI with an admin dump.
3. Cloud Function + Storage. Heavier; no need at this batch size.

## Product

Admin (web chips / mobile grid) → **Export Directory** → dialog:

```
Download directory
[ CSV ]   [ Excel ]
```

CSV filename `prarobdho95-directory-YYYY-MM-DD.csv`.  
Excel filename `prarobdho95-directory-YYYY-MM-DD.xls`.

Snackbar: `Exported N members` (or an error). Cancel leaves no file.

**Columns, in order:** Student ID, Name, Nickname, Email, Mobile, Alternate Phone, Department, Hall, Hall Room, Profession, Professional Details, Company, Work Location, LinkedIn, Blood Group, Date of Birth, Current Country, Current District, Current Address, Residential Area, Home District, Polo Size, Role, Approval Status.

Department / hall / country use the same helpers as Directory (`departmentFrom`, `hallFrom`, `countryOrDefault`). Sort by student ID then name. Blank student ID last.

## Left to the builder

- How the web download vs mobile share is implemented.
- Loading indicator while Firestore is read.
