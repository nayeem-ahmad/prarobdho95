# Family child gender and year of birth

**Date:** 2026-12-19  
**Status:** Approved (go ahead)

## Intent

Let admins record a child’s gender and year of birth on the existing Family card so classmates can see son/daughter and a rough age. Same visibility as the rest of the family record.

## Goals

- Each child has optional `gender` (`son` / `daughter`) and optional `birthYear` (four-digit).
- Name remains enough to keep a child row.
- View shows a single line: `Amina · daughter · ~12`.
- Age is `current calendar year − birthYear`, prefixed with `~`.
- Existing `childrenNames` string lists still load.

## Non-goals

- Full date of birth, photos, or a family tree.
- Directory, Insights, CSV, or feed-activity.
- Spouse gender or spouse year.
- Required gender or year.

## Anti-goals

- Family fields on `users/{uid}`.
- A member flipping visibility flags.

## Approaches

1. **Keep `childrenNames` and add parallel arrays** (`genders`, `birthYears`). Easy to desync. Rejected.
2. **Replace with `children: [{name, gender, birthYear}]`** (chosen). Read old `childrenNames` on load; write only `children`.
3. **Subcollection per child.** Too heavy for at most 12 names.

## Product

```
Family
  Spouse / partner name
  Child
    Child name
    Gender          [ blank | Son | Daughter ]
    Year of birth   [ YYYY ]
  Show to this member / Show to classmates   // unchanged
```

Copy: `Gender`, `Year of birth`, dropdown `Son` / `Daughter`. Blank gender and year are allowed.

Caps unchanged: name 80 chars, at most 12 children. Birth year 1980–2100. Unknown gender or year is omitted from the view line.

## Data

```
{
  spouseName: string,
  children: [
    { name: string, gender: '' | 'son' | 'daughter', birthYear?: int }
  ],
  visibleToSelf: bool,
  visibleToFriends: bool
}
```

`fromMap` prefers `children`; if missing, maps `childrenNames` to `{name}` only. `toMap` writes `children` and does not write `childrenNames`. Blank-name rows are dropped.

## Access

Unchanged from the Family spec. Gender and year follow the same read/write rules as names.

## Surfaces

`FamilyCard` on user detail, My Profile, and admin member form.

## Builder calls

- `FamilyChild` lives next to `FamilyInfo`. `ageIn(nowYear)` and `displayLine(nowYear:)` are pure.
- Firestore rules validate each child map (name, gender, optional year).
- Do not bump `VERSION` / `pubspec.yaml`.
