# Messaging (1:1 + live batch room)

**Date:** 2026-12-16  
**Status:** Approved

## Intent

Approved members can talk 1:1 and in one live room for the whole Prarobdho 95 batch. Home stays the editorial square. Admin Notifications stay one-way official pings. Chat is the informal, sequential thread.

## Approaches considered

1. **In-app Firestore chat** — `conversations` + `messages` subcollection.
2. **Directory deep-links** — WhatsApp/email; batch lives in an external group.
3. **Hosted SDK** (GetStream / Sendbird).

**Picked:** 1.

## Decisions

- Live batch room: every approved member can send. Mute is in v1.
- First-class nav: web left-rail tab and mobile bottom tab, path `/messages`.
- Inbox first: chat list with **Prarobdho 95** pinned at the top.
- Ship 1:1 and the batch room together. Text only in v1.
- Web: Directory-style master-detail. Phone: list, then thread with back.
- Web rail: Home, Directory, Messages, Feedback (, Admin).
- Mobile: Home, Messages, Directory. Can post: Home, Post, Messages, Directory.
- Message on another member’s profile and Directory row. Uses `mergedToUid`.
- Inbox compose: pick one approved member.
- `messagingEnabled` in Admin Settings, default on (missing = on).
- Sender deletes own. Admin/superAdmin (not groupAdmin) can delete any batch message.
- Spark: in-app Firestore only. Pending members cannot read or send.

## Goals

- Two conversation types: `dm` and one `batch`.
- Real-time list and thread for approved members on web and phone.
- Unread badge on the Messages tab (muted conversation does not badge).
- Feature can be turned off from Settings.

## Non-goals / anti-goals

- Member-created groups.
- College-group A/B/C/D as chat rooms.
- Voice notes, reactions, disappearing messages, per-message read receipts.
- Copying each chat message into `users/{uid}/notifications`.
- A 400-person `memberIds` array on the batch doc.
- Building on the current world-readable `messages` rules.

## Data

```
conversations/batch
  type: batch
  title: Prarobdho 95
  lastText, lastAt, lastSenderName
  mutedBy: [uid]
  lastReadAtBy: { uid: timestamp }

conversations/{minUid_maxUid}
  type: dm
  memberIds: [uidA, uidB]
  lastText, lastAt, lastSenderName
  mutedBy, lastReadAtBy

conversations/{id}/messages/{messageId}
  senderId, senderName, senderPhotoUrl, text, createdAt
```

## Copy

- Empty batch thread: `Say hello to the batch.`
- Empty DM: `Send a message.`
- Invalid empty send: `Enter a message`
- Over 2000 chars: `Message is too long`
- Flag off: `Messaging is turned off`
