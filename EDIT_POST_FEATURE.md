# Edit Post Feature

## Overview
Users can now edit their own posts. They can update the post text and modify tagged members, but cannot change the attached image.

## Implementation Details

### 1. Service Updates

#### PostService (`lib/services/post_service.dart`)
- Added `updatePost()` method:
  - Parameters: `postId`, `text`, `taggedMembers`
  - Updates post text and tagged members in Firestore
  - Does NOT allow changing images (immutable after posting)
  - Logs successful updates

### 2. UI Components

#### EditPostScreen (`lib/screens/edit_post_screen.dart`)
- New screen for editing posts
- Pre-fills existing post text
- Pre-selects tagged members
- Features:
  - Display author info (read-only)
  - Multi-line text editor
  - Tag members button with count
  - Show tagged members as removable chips
  - Display existing image (read-only, cannot be changed)
  - Save button in AppBar (disabled if text is empty)
  - Loading state while saving
  - Success/error feedback

#### UpdatesScreen Updates (`lib/screens/updates_screen.dart`)
- Added three-dot menu (⋮) for post options
- Menu appears on top-right of own posts only
- Menu items:
  - Edit (with pencil icon)
  - Delete (with trash icon in red)
- Opens EditPostScreen when Edit is selected
- Shows delete confirmation when Delete is selected
- Refreshes feed after successful edit
- Added `_handleEdit()` method

#### CommentsScreen Updates (`lib/screens/comments_screen.dart`)
- Added three-dot menu in AppBar (top-right)
- Menu appears only for own posts
- Menu items:
  - Edit Post (with pencil icon)
  - Delete Post (with trash icon in red)
- Opens EditPostScreen when Edit Post is selected
- Shows delete confirmation when Delete Post is selected
- Navigates back to Updates screen after successful edit or delete
- Shows success message
- Added `_handleEditPost()` and `_handleDeletePost()` methods

## User Flow

### Editing a Post from Updates Feed

1. User sees their own post in Updates feed
2. Three-dot menu (⋮) appears in post header (top-right)
3. User taps the menu icon
4. Popup menu shows two options:
   - Edit (with pencil icon)
   - Delete (with trash icon in red)
5. User selects "Edit"
6. EditPostScreen opens with:
   - Pre-filled post text
   - Currently tagged members (can be modified)
   - Existing image (displayed but cannot be changed)
7. User modifies text and/or tags
8. User taps "Save" in AppBar
9. Post is updated in Firestore
10. User returns to Updates feed
11. Success message appears
12. Feed refreshes showing updated post

### Editing a Post from Comments Screen

1. User opens their own post to view comments
2. Three-dot menu appears in AppBar (top-right)
3. User taps the menu icon
4. Popup menu shows:
   - Edit Post
   - Delete Post (in red)
5. User selects "Edit Post"
6. EditPostScreen opens (same as above)
7. After saving, returns to Updates feed (not Comments screen)
8. Success message appears

### Deleting a Post

1. User taps three-dot menu on own post
2. Selects "Delete" (or "Delete Post" from Comments screen)
3. Confirmation dialog appears: "Are you sure you want to delete this post? This will also delete all comments."
4. User confirms deletion
5. Post and all comments are deleted
6. Returns to Updates feed (if in Comments screen)
7. Success message: "Post deleted"

## What Can Be Edited

✅ **Can be edited:**
- Post text content
- Tagged members (add or remove)

❌ **Cannot be edited:**
- Post image (immutable)
- Post author
- Post creation date
- Likes and comments (preserved)

## Technical Details

### Firestore Update
```dart
{
  'text': 'Updated post text',
  'taggedMembers': [
    {
      'uid': 'user_id',
      'name': 'John Doe',
      'studentId': '123456'
    }
  ]
}
```

### UI States

1. **Normal State**: Edit button visible for own posts only
2. **Editing State**: EditPostScreen with pre-filled data
3. **Saving State**: Disabled save button, loading indicator
4. **Success State**: Navigate back, show success message, refresh feed
5. **Error State**: Show error message, stay on edit screen

## Validation

- Text cannot be empty (save button disabled)
- Tagged members are optional
- No changes to image allowed

## User Experience Features

- **Visual Feedback**: 
  - Three-dot menu (⋮) for cleaner UI
  - Menu only appears on own posts
  - Edit option with pencil icon
  - Delete option with trash icon in red
  - Disabled save button when text is empty
  - Loading state during save
  
- **Error Handling**:
  - Shows error message if update fails
  - Keeps user on edit screen to retry
  - Shows error if delete fails
  
- **Success Handling**:
  - Returns to Updates feed
  - Shows success message ("Post updated successfully" or "Post deleted")
  - Automatically refreshes to show changes

## Access Control

- Three-dot menu only visible if:
  - Post author UID matches current user UID
  - User is logged in
- Menu options:
  - Edit: Opens edit screen
  - Delete: Shows confirmation dialog

## Files Modified

1. `lib/services/post_service.dart` - Added `updatePost()` method
2. `lib/screens/edit_post_screen.dart` - New edit post screen
3. `lib/screens/updates_screen.dart` - Added edit button and handler
4. `lib/screens/comments_screen.dart` - Added edit button in AppBar

## Testing

To test the feature:
1. Create a post as any user
2. Verify three-dot menu appears only on your own posts
3. Tap the three-dot menu
4. Verify menu shows "Edit" and "Delete" options
5. Select "Edit"
6. Verify post text is pre-filled
7. Verify tagged members are pre-selected
8. Verify image is shown but cannot be changed
9. Try to save with empty text (should be disabled)
10. Modify text and/or tags
11. Tap Save
12. Verify success message appears
13. Verify Updates feed shows updated post
14. Test editing from Comments screen (three-dot menu in AppBar)
15. Test deleting a post from the menu
16. Verify confirmation dialog appears
17. Confirm deletion and verify post is removed
18. Test that other users cannot see the menu on your posts

## Future Enhancements

Potential improvements:
1. ✅ Allow changing/removing post image
2. ✅ Show edit history (timestamp of edits)
3. ✅ Add "Edited" badge on edited posts
4. ✅ Allow undoing recent edits
5. ✅ Preview changes before saving
6. ✅ Notify previously tagged members when removed
