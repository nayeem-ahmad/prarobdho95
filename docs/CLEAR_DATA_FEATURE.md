# Clear All Data Feature

## Overview
A comprehensive data management feature that allows **Super Admins** to permanently delete all data from the Firestore database and Firebase Storage. This is a critical administrative tool with strong safety measures.

## Access Control
- **Only Super Admins** can access this feature
- Regular admins and group admins will see an "Access Denied" message
- Role verification is performed on screen load

## Features

### 1. Selective Data Clearing
Super Admins can choose which data to delete:

#### Database Collections:
- ✅ **Users** - All user profiles and data
- ✅ **Notices** - All announcements and notices
- ✅ **Galleries & Media** - All photo galleries and media items (including subcollections)
- ✅ **Verification Codes** - All email verification codes

#### Storage:
- ✅ **All Files** - Profile pictures, notice banners, gallery covers, and gallery media files

### 2. Safety Mechanisms

#### Account Protection
- **Super Admin Account Preserved** - The currently logged-in super admin's account is NEVER deleted, even if "Users" is selected
- This ensures you always have access to restore data or perform other operations
- All other users will be deleted as selected

#### Double Confirmation
1. User must select which data to clear using checkboxes
2. A confirmation dialog appears with:
   - List of all data that will be deleted
   - Warning about permanent deletion
   - Text input requiring user to type "DELETE ALL"
   - Cancel and confirm buttons

#### Visual Warnings
- Entire screen has red warning theme
- "DANGER ZONE" warning card at the top
- Multiple warnings about irreversibility
- Recommendation to create backups

### 3. Real-Time Progress
During the deletion process:
- Shows a progress card with live counters
- Displays number of items deleted in each category:
  - Users deleted
  - Notices deleted
  - Galleries deleted
  - Media items deleted
  - Verification codes deleted
  - Storage files deleted
- Updates in real-time as deletion progresses

### 4. Storage Management
When "All Files" is selected, the system:
1. Deletes all files in `profile_pictures/` folder
2. Deletes all files in `notice_banners/` folder
3. Deletes all files in `gallery_covers/` folder
4. Deletes all files in `gallery_media/` folder
5. Recursively deletes all subfolders
6. Shows progress count of deleted files

### 5. Error Handling
- Try-catch blocks for all operations
- Continues even if some files can't be deleted
- Shows detailed error messages
- User-friendly error notifications

## User Interface

### Screen Layout
1. **Warning Card** (Red)
   - Danger zone header with warning icon
   - Clear explanation of irreversibility
   - Backup recommendation

2. **Selection Card**
   - Checkbox list for database collections
   - Checkbox list for storage
   - Icons for each data type
   - Descriptions of what will be deleted

3. **Clear Button**
   - Large, prominent red button
   - Disabled if nothing is selected
   - Shows "Clearing Data..." during operation
   - Loading spinner when active

4. **Progress Card** (While Clearing)
   - Shows real-time deletion counts
   - Updates as each item is deleted
   - Blue theme for progress indication

5. **Result Card** (After Completion)
   - Green for success, red for error
   - Detailed summary of deleted items
   - Clear confirmation message

6. **Information Card**
   - Important warnings and notes
   - Colored bullet points
   - Key information about the operation

## Navigation

### Access Methods
1. From Admin Screen → "Clear All Data" button (red, only visible to super admins)
2. Direct route: `/clear-data`

### Integration
- Button added to Admin Screen (only for super admins)
- Route registered in `main.dart`
- Seamless navigation flow

## Technical Implementation

### Files Created/Modified

1. **lib/screens/clear_data_screen.dart** (NEW)
   - Main screen implementation
   - All deletion logic
   - UI components
   - Safety confirmations

2. **lib/screens/admin_screen.dart** (MODIFIED)
   - Added "Clear All Data" button for super admins
   - Red button with delete icon

3. **lib/main.dart** (MODIFIED)
   - Added `/clear-data` route
   - Imported ClearDataScreen

### Key Functions

#### `_clearAllData()`
- Shows confirmation dialog
- Validates user input ("DELETE ALL")
- Orchestrates deletion process
- **Skips current super admin's user document**
- Updates progress in real-time
- Shows final results

#### `_clearFirebaseStorage()`
- Deletes files from Firebase Storage
- Handles all storage folders
- Recursive folder deletion
- Progress tracking

#### `_deleteStorageFolder(Reference folderRef)`
- Recursively deletes storage folders
- Deletes all files in folder
- Handles subfolders
- Error resilient

### Database Collections Cleared
```dart
firestore.collection('users')
firestore.collection('notices')
firestore.collection('galleries')
firestore.collection('galleries/{id}/media')  // Subcollection
firestore.collection('verificationCodes')
```

### Storage Folders Cleared
```dart
storage.ref('profile_pictures')
storage.ref('notice_banners')
storage.ref('gallery_covers')
storage.ref('gallery_media')
```

## Usage Instructions

### For Super Admins

1. **Navigate to Admin Screen**
   - Tap on "Admin" tab in bottom navigation

2. **Access Clear Data Feature**
   - Tap the red "Clear All Data" button
   - Only visible to super admins

3. **Select Data to Delete**
   - Check boxes for database collections you want to clear
   - Check "All Files" if you want to delete storage files
   - At least one option must be selected

4. **Initiate Deletion**
   - Tap "Clear Selected Data" button
   - Read the confirmation dialog carefully
   - Type "DELETE ALL" exactly (case-sensitive)
   - Tap "DELETE ALL DATA" to confirm

5. **Monitor Progress**
   - Watch real-time counters
   - Wait for completion
   - Don't close the app during deletion

6. **Review Results**
   - Check the summary of deleted items
   - Verify all expected data was removed

### Important Notes

⚠️ **CRITICAL WARNINGS:**
- This operation is **IRREVERSIBLE**
- Always create a backup before using this feature
- Large datasets may take several minutes to clear
- Don't close the app during deletion
- Network connectivity is required

💾 **Backup Recommendations:**
- Export user data to CSV before clearing
- Download important media files
- Save copies of critical notices
- Use Firebase Console export features

🔒 **Security:**
- Only super admins can access this feature
- **Your super admin account is always preserved**
- Requires explicit confirmation
- Text validation prevents accidental deletion
- Multiple warnings throughout the process

## Error Scenarios

### Handled Errors
1. **Network failures** - Operation stops, shows error message
2. **Permission errors** - Skips problematic files, continues
3. **Missing collections** - Safely handles non-existent data
4. **Storage access issues** - Logs error, continues with other files

### Recovery
- If an error occurs, check the error message
- Verify your super admin permissions
- Check network connectivity
- Try again for remaining data

## Benefits

1. **Complete Data Reset** - Start fresh with clean database
2. **Storage Cleanup** - Free up Firebase Storage space
3. **Testing Aid** - Useful for development and testing
4. **Selective Deletion** - Choose exactly what to remove
5. **Safe Operation** - Multiple confirmations prevent accidents
6. **Transparent Process** - Real-time progress visibility

## Use Cases

1. **Development/Testing**
   - Clear test data between testing cycles
   - Reset to clean state for demos

2. **Data Migration**
   - Clear old data before importing new dataset
   - Prepare for system upgrade

3. **Storage Management**
   - Free up Firebase Storage quota
   - Remove unused files

4. **Privacy Compliance**
   - Complete data removal when required
   - Comply with data deletion requests

## Future Enhancements (Potential)

- [ ] Export data before deletion (automatic backup)
- [ ] Scheduled deletion jobs
- [ ] Partial deletion (by date range, user group, etc.)
- [ ] Deletion logs and audit trail
- [ ] Restore from backup functionality
- [ ] Dry-run mode (preview what would be deleted)

## Related Features

- **CSV Import** - Import users after clearing data
- **Member Management** - Add users individually
- **Role Management** - Assign roles to new users
- **Update Role to Superadmin** - Gain access to this feature

---

**Version:** 1.0  
**Last Updated:** October 4, 2025  
**Feature Type:** Critical Admin Tool  
**Access Level:** Super Admin Only
