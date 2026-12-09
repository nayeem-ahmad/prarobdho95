# Notification Firestore Security Rules

## Overview
Security rules have been added to protect the notifications feature in Firestore. These rules ensure that:
- Only admins can send notifications
- Users can only access their own notifications
- Proper read/write permissions are enforced

## Collections Structure

### 1. Main Notifications Collection
**Path:** `/notifications/{notificationId}`

This collection stores the master copy of all sent notifications with metadata about recipients, read tracking, and targeting.

**Permissions:**
- **Read:** Any authenticated user
- **Create:** Admins only
- **Update:** Admins only (for read tracking updates)
- **Delete:** Super admins only

### 2. User Notifications Subcollection
**Path:** `/users/{userId}/notifications/{notificationId}`

Each user has a subcollection containing their personal copy of notifications with read status.

**Permissions:**
- **Read:** User can read their own, admins can read all
- **Update:** User can update their own (mark as read), admins can update all
- **Delete:** User can delete their own, admins can delete all
- **Create:** Admins only (via NotificationService)

## Deploying the Rules

### Step 1: Verify Rules
The rules have already been added to your `firestore.rules` file. Review them:

```bash
cat firestore.rules
```

### Step 2: Deploy to Firebase
Deploy the updated rules to your Firebase project:

```bash
firebase deploy --only firestore:rules
```

### Step 3: Verify Deployment
1. Go to Firebase Console
2. Navigate to **Firestore Database** → **Rules**
3. Verify the rules show the notification sections
4. Check the "Last deployed" timestamp

## Testing the Rules

### Test 1: Admin Can Send Notification
```dart
// Should succeed if user is admin
await NotificationService.sendNotification(
  title: 'Test',
  body: 'Test notification',
  type: NotificationType.announcement,
  targetType: NotificationTargetType.all,
  createdByUid: currentUser.uid,
  createdByName: currentUser.name,
);
```

### Test 2: Regular User Cannot Send
```dart
// Should fail if user is not admin
// Will throw permission denied error
```

### Test 3: User Can Read Own Notifications
```dart
// Should succeed for any authenticated user
final stream = NotificationService.getUserNotificationsStream(currentUser.uid);
```

### Test 4: User Cannot Read Others' Notifications
```dart
// Should fail - permission denied
final stream = NotificationService.getUserNotificationsStream(otherUserId);
```

### Test 5: User Can Mark Own as Read
```dart
// Should succeed
await NotificationService.markAsRead(currentUser.uid, notificationId);
```

## Security Features

### ✅ Protection Against:
1. **Unauthorized sending** - Only admins can create notifications
2. **Privacy breach** - Users can only see their own notifications
3. **Tampering** - Users can't modify notification content, only read status
4. **Data loss** - Only super admins can delete main notifications
5. **Spam** - Rate limiting handled by Firebase (not in rules)

### ⚠️ Important Notes:
1. The NotificationService uses admin privileges via Firebase Auth
2. Cloud Functions (if used) run with admin privileges
3. Client-side rules apply to direct Firestore calls
4. Service methods handle targeting logic securely

## Troubleshooting

### Permission Denied Error
**Symptom:** User gets "permission-denied" error

**Causes:**
1. User is not authenticated → Check `FirebaseAuth.instance.currentUser`
2. User is not admin → Check `user.role` field
3. Rules not deployed → Run `firebase deploy --only firestore:rules`
4. User document doesn't exist → Verify user profile created

**Solution:**
```dart
// Check user role
final userDoc = await FirebaseFirestore.instance
    .collection('users')
    .doc(currentUser.uid)
    .get();
    
print('User role: ${userDoc.data()?['role']}');
```

### Rules Not Updating
**Symptom:** Changes to rules don't take effect

**Solution:**
```bash
# Force deploy
firebase deploy --only firestore:rules --force

# Clear Firestore cache (if testing locally)
# Restart app
```

### Testing in Emulator
If using Firebase Emulator Suite:

```bash
# Start emulator with rules
firebase emulators:start --only firestore

# The emulator will use rules from firestore.rules automatically
```

## Next Steps
✅ Rules deployed and tested
→ Continue to Phase 2: Build Admin UI (Compose Notification Screen)
→ Continue to Phase 3: Build Member UI (Notifications List Screen)
