# Web Admin inbox

**Date:** 2026-12-16  
**Status:** Approved

## Intent

Web Admin is the queue an admin works: pending memberships and open feedback, with other tools one chip away.

## Goals

- Land on pending approvals and open feedback.
- Approve, reject, and mark feedback done on this page.
- Keep today’s role gates.
- Drop the square grid, Details dump, and nested back button on web.

## Non-goals

- Mobile Admin Panel (profile menu) stays the square grid.
- Do not embed Home, Notices, Members, or other editors in Admin.
- No comment composer on Admin.
- No scheduled-posts column.
- Feedback rail tab unchanged.
- Do not bump `VERSION` / `pubspec.yaml`.

## Anti-goals

- Empty queues hiding the chips.
- Group admins facing empty approval columns.
- Clear Data looking like a primary action.

## Constraints

- Admin web tab is groupAdmin+ (`HomeNav` already hides it from members).
- Approvals and feedback Done are admin/superAdmin only (`RoleService.isAdmin`), same as today.
- groupAdmin can manage members in their group only.
- Import CSV and Clear Data remain superAdmin only.
- `AppNavigator.go(AppPaths.feedback)` switches the rail to Feedback.

## Approaches

1. **Operations dashboard** — attention strip and grouped cards. Launcher, not the work.
2. **Workspace with inner nav** — second sidebar; pane is the tool. More chrome.
3. **Inbox first, work on this page** (chosen). Queues are the landing; Approve / Reject / Done happen on the rows. Lists-only (open existing screens) was rejected as an extra hop.

## Product

Web `AdminScreen` (`ResponsiveUtils.useWebLayout`): no AppBar. Chip row, then two columns for admin/superAdmin.

**Chips** (open existing screens), mockup order:

- groupAdmin: Members
- admin+: Members, Home, Notices, Memories, Notifications, Settings
- superAdmin also: Import CSV, Clear Data (danger)

**Pending approvals:** name, student ID, department, email, Directory match tag, Approve, Reject. Empty copy: `No pending requests`.

**Open feedback:** text, type label, vote count, author, Done. Empty copy: `No open feedback`. Tap the row (not Done) to open `/feedback`. No comment box.

**Group admin:** chips only, no inbox columns.

Phone Admin Panel keeps today’s square buttons, role badge, and Details cards.
