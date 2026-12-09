# Member Tagging Feature

## Overview
Members can now be tagged in posts using their Student ID. Tagged members receive notifications and are displayed in the post.

## Implementation Details

### 1. Data Model Updates

#### Post Model (`lib/models/post.dart`)
- Added `TaggedMember` class to store tagged member information:
  - `uid`: User's Firebase UID
  - `name`: Display name
  - `studentId`: Student ID number
  
- Updated `Post` model to include:
  - `List<TaggedMember> taggedMembers`: List of tagged members
  - Updated `fromFirestore()`, `toFirestore()`, and `copyWith()` methods

### 2. Service Updates

#### PostService (`lib/services/post_service.dart`)
- Updated `createPost()` method to accept `taggedMembers` parameter
- Automatically sends notifications to all tagged members when post is created
- Notification includes:
  - Title: "Tagged in Post"
  - Body: "[Author name] tagged you in a post"
  - Action: Links to the post (`view_post` with `postId`)
- Added `getPostById()` method to fetch a single post by ID
  - Returns `Post?` (nullable if post not found or deleted)
  - Used by notification handler to load post when tapped

### 3. UI Components

#### MemberTagSelector Widget (`lib/widgets/member_tag_selector.dart`)
- New dialog widget for selecting members to tag
- Features:
  - Real-time search by name or student ID
  - Displays member profile pictures
  - Shows selected members as chips
  - Checkbox selection with tap toggle
  - Live member count in "Done" button

#### CreatePostScreen Updates (`lib/screens/create_post_screen.dart`)
- Gallery, Camera, and Tag buttons in same row with equal width
- Tag button shows count when members are tagged (e.g., "1", "2", "3")
- Displays tagged members as removable chips below buttons
- Chips show format: "Name (Student ID)"
- Tags are passed to PostService when creating post

#### UpdatesScreen Updates (`lib/screens/updates_screen.dart`)
- Tagged members displayed below post text
- Shows person icon followed by comma-separated member names
- Member names are clickable (can be extended to show profile)
- Names styled in primary theme color with medium weight

#### NotificationsScreen Updates (`lib/screens/notifications_screen.dart`)
- Handles `view_post` action type
- Tapping notification with post action:
  1. Shows loading indicator
  2. Fetches post by ID from Firestore
  3. Opens CommentsScreen with the post
  4. Shows error message if post is deleted/unavailable
- Falls back to default notification detail dialog for other action types

#### CommentsScreen Updates (`lib/screens/comments_screen.dart`)
- Updated AppBar to use theme color (removed hardcoded color)

## User Flow

### Creating a Post with Tags

1. User opens Create Post screen
2. Writes post text
3. Three buttons in one row: Gallery | Camera | Tag
4. Clicks "Tag" button (shows count if members already tagged)
5. Search/select members from dialog:
   - Search by name or student ID
   - Select multiple members with checkboxes
   - See selection count in real-time
6. Click "Done" to confirm selection
7. Tagged members appear as chips below buttons
8. User can remove tags individually by clicking X on chip
9. Submit post
10. Tagged members receive notifications

### Viewing Tagged Posts

1. Posts show tagged members below text content
2. Format: "👤 Name1, Name2, Name3"
3. Names are clickable (ready for profile navigation)
4. Tags appear before images

### Opening Post from Notification

1. Tagged member receives "Tagged in Post" notification
2. Member taps notification
3. App shows loading indicator
4. Post is fetched from Firestore
5. CommentsScreen opens showing the full post
6. If post is deleted, shows "This post is no longer available"

## Database Structure

### Firestore Posts Collection
```json
{
  "posts": {
    "post_id": {
      "text": "Post content",
      "imageUrl": "...",
      "authorUid": "...",
      "authorName": "...",
      "createdAt": "timestamp",
      "taggedMembers": [
        {
          "uid": "user_firebase_uid",
          "name": "John Doe",
          "studentId": "123456"
        }
      ]
    }
  }
}
```

## Notifications

Tagged members receive:
- Type: `NotificationType.system`
- Target: `NotificationTargetType.individual`
- Action: `view_post` with `postId` in actionData
- Tapping notification:
  1. Marks notification as read
  2. Fetches post from Firestore
  3. Opens CommentsScreen with the post
  4. Handles deleted posts gracefully

## Future Enhancements

Potential improvements:
1. ✅ Click member name to view their profile
2. ✅ Autocomplete member search as you type
3. ✅ Recent/frequent tag suggestions
4. ✅ Tag member in comments (not just posts)
5. ✅ Filter posts by tagged member
6. ✅ Privacy settings for who can tag you
7. ✅ Tag mentions in text (e.g., @username)

## Files Modified

1. `lib/models/post.dart` - Added TaggedMember class and updated Post model
2. `lib/services/post_service.dart` - Added tagging support, notifications, and getPostById method
3. `lib/widgets/member_tag_selector.dart` - New member selection dialog
4. `lib/screens/create_post_screen.dart` - Three-button row layout and tagging UI
5. `lib/screens/updates_screen.dart` - Display tagged members in posts
6. `lib/screens/notifications_screen.dart` - Handle view_post action to open posts
7. `lib/screens/comments_screen.dart` - Updated AppBar to use theme color

## Testing

To test the feature:
1. Create a post and tag one or more members
2. Verify Gallery, Camera, and Tag buttons are in same row with equal width
3. Verify Tag button shows count (e.g., "1", "2") when members are tagged
4. Verify tagged members appear as chips during creation
5. Submit post
6. Check tagged members receive notifications
7. Tap the notification on a tagged member's device
8. Verify the post opens in CommentsScreen
9. View post in Updates feed
10. Verify tagged members are displayed below post text
11. Test search functionality in tag selector
12. Test removing tags before posting
13. Test notification with deleted post (should show error message)
