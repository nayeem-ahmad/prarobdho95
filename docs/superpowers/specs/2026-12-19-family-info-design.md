# Minimum family info (admin-private)

**Date:** 2026-12-19  
**Status:** Approved (yolo)

## Intent

Let admins record a small family record for each classmate without putting it on the public `users` document. Default is admin-only. Two switches can reveal it to the member and to the rest of the batch.

## Goals

- Store spouse/partner name and children’s names.
- Admins (admin / superAdmin) always see and edit the record, including the two visibility switches.
- `visibleToFriends` shows the record to other approved members on that classmate’s profile.
- `visibleToSelf` shows the record to the member on My Profile and on their own profile. When it is on, they may edit the names. They cannot change the switches.
- Both switches default off.
- Missing record: admins still see an empty Family card; everyone else sees nothing.

## Non-goals

- Directory columns, Insights, CSV import, or feed-activity cards.
- groupAdmin access (same bar as Settings / Approvals).
- Photos, dates of birth, or a full family tree.
- Cloud Functions.

## Anti-goals

- Family fields on `users/{uid}` (Directory already loads those docs).
- A member listing the `family` collection.
- A member flipping visibility flags.

## Approaches

1. **Fields on `users/{uid}`.** Leaks to every Directory client. Rejected.
2. **Separate `family/{uid}` with its own rules** (chosen). Get-by-id from profile screens. List is admin-only.
3. **Subcollection `users/{uid}/private/family`.** Same security, extra path. Rejected as needless nesting.

## Product

```
Family
  Spouse / partner name    [ text ]
  Children                 [ name ] [+]
  Show to this member      [ switch ]   // admin only
  Show to classmates       [ switch ]   // admin only
```

Copy:

- Section title: `Family`
- Spouse field: `Spouse / partner name`
- Child field: `Child name`
- Add: `Add child`
- Empty view: `No family info recorded`
- Self switch: `Show to this member`
- Friends switch: `Show to classmates`

Caps: spouse 80 chars; each child name 80 chars; at most 12 children. Blank child rows are dropped on save.

## Data

Collection `family`, document id = member `users` id.

```
{
  spouseName: string,
  childrenNames: string[],
  visibleToSelf: bool,      // default false
  visibleToFriends: bool,   // default false
  updatedAt: timestamp,     // optional
  updatedBy: string         // optional uid
}
```

## Access

| Actor | Read | Write details | Write switches | Create / delete |
| --- | --- | --- | --- | --- |
| admin / superAdmin | always | yes | yes | yes |
| owner | if `visibleToSelf` | if `visibleToSelf` | no | no |
| other approved member | if `visibleToFriends` | no | no | no |
| groupAdmin / pending / signed-out | no (unless they match a row above) | no | no | no |

## Surfaces

- `UserDetailScreen` (Directory profile)
- `ProfileScreen` (My Profile)
- `MemberFormScreen` (admin add/edit)

Save of the family doc is paired with the existing profile save. No feed-activity for family writes.

## Builder calls

- `FamilyAccess` is a pure helper. `FamilyCard` is a widget with injected `FamilyInfo`.
- `FamilyService` reads/writes `family/{uid}`.
- Do not bump `VERSION` / `pubspec.yaml`.
