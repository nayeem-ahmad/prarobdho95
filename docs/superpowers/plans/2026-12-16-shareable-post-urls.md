# Shareable post URLs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Opening a post sets `/posts/{id}` so the URL can be shared; that URL opens the post in the browser.

**Architecture:** Extend `AppPaths` with post paths. Router stacks `PostDetailScreen` on Home when the path is a post. Share uses `https://prarobdho95.org/posts/{id}`.

**Tech Stack:** Flutter path URL strategy, existing `AppRouterDelegate`, `PostService.getPostById`, `share_plus` on mobile, clipboard on web.

**Spec:** `docs/superpowers/specs/2026-12-16-shareable-post-urls-design.md`

## Global Constraints

- Canonical origin `https://prarobdho95.org`.
- Do not bump VERSION / pubspec version in the feature commit.
- Members-only posts; signed-out visitors keep the path and sign in first.
- No App Links. Missing post copy: `This post is no longer available`.

## Review Focus

- Browser back from a post returns to Home with the overlay closed.
- `/posts/` and `/posts/a/b` resolve to Home.
- Share is offered to members who cannot edit or delete.
- Landing on a post URL while signed out continues to that post after Google sign-in.
- Tapping like/comment on a card still does those actions; opening the post is a separate tap.

---

### Task 1: AppPaths post URLs

**Files:**
- Modify: `lib/utils/app_paths.dart`
- Test: `test/app_paths_test.dart`

**Interfaces:**
- Produces: `AppPaths.post(String id) -> String`, `AppPaths.postIdFrom(String path) -> String?`

- [ ] **Step 1: Write the failing tests** in `test/app_paths_test.dart` for `post`, `postIdFrom`, `resolveSignedIn`, `homeTabFor`.
- [ ] **Step 2: Run tests and confirm they fail**
- [ ] **Step 3: Implement post path helpers**
- [ ] **Step 4: Run tests and confirm they pass**

### Task 2: Share URL helper

**Files:**
- Create: `lib/utils/post_links.dart`
- Test: `test/post_links_test.dart`

- [ ] **Step 1: Write failing tests** for `PostLinks.shareUrl`
- [ ] **Step 2: Run tests and confirm they fail**
- [ ] **Step 3: Implement `PostLinks.shareUrl` and `PostLinks.copyOrShare`**
- [ ] **Step 4: Run tests and confirm they pass**

### Task 3: Open and Share on cards

**Files:**
- Modify: `lib/screens/updates_screen.dart`
- Test: `test/desktop_post_card_test.dart`

- [ ] **Step 1: Write failing tests** that a member sees Share, and tapping the card calls `AppNavigator.go` with `/posts/{id}`
- [ ] **Step 2: Run tests and confirm they fail**
- [ ] **Step 3: Wire card tap and Share on overflow**
- [ ] **Step 4: Run tests and confirm they pass**

### Task 4: Router post overlay

**Files:**
- Create: `lib/screens/post_detail_screen.dart`
- Modify: `lib/app_router.dart`

- [ ] **Step 1: Stack PostDetailScreen when `postIdFrom(_path)` is set**
- [ ] **Step 2: Load by id; missing post snackbar then Home**
- [ ] **Step 3: Close restores Home; run `flutter test`**
