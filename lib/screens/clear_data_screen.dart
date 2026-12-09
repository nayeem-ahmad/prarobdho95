import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../models/user_role.dart';

class ClearDataScreen extends StatefulWidget {
  const ClearDataScreen({super.key});

  @override
  State<ClearDataScreen> createState() => _ClearDataScreenState();
}

class _ClearDataScreenState extends State<ClearDataScreen> {
  bool _isClearing = false;
  String? _resultMessage;
  bool _clearStorage = false;
  bool _clearUsers = true;
  bool _clearNotices = true;
  bool _clearGalleries = true;
  bool _clearVerificationCodes = true;
  
  int _deletedUsers = 0;
  int _deletedNotices = 0;
  int _deletedGalleries = 0;
  int _deletedMedia = 0;
  int _deletedVerificationCodes = 0;
  int _deletedFiles = 0;
  
  UserRole? _currentUserRole;
  bool _isLoadingRole = true;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    final user = FirebaseService.currentUser;
    if (user != null) {
      final role = await RoleService.getUserRole(user.uid);
      setState(() {
        _currentUserRole = role;
        _isLoadingRole = false;
      });
    } else {
      setState(() {
        _isLoadingRole = false;
      });
    }
  }

  Future<void> _clearAllData() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
            SizedBox(width: 12),
            Text('⚠️ DANGER ZONE'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This action will PERMANENTLY DELETE:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              if (_clearUsers) const Text('• All user profiles (except your super admin account)'),
              if (_clearNotices) const Text('• All notices'),
              if (_clearGalleries) const Text('• All galleries and media'),
              if (_clearVerificationCodes) const Text('• All verification codes'),
              if (_clearStorage) const Text('• All uploaded files in storage'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: const Text(
                  '⚠️ This operation CANNOT be undone!\n\nMake sure you have a backup before proceeding.',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Type "DELETE ALL" to confirm:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'DELETE ALL',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  // Store the value for validation
                  _confirmationText = value;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_confirmationText == 'DELETE ALL') {
                Navigator.of(context).pop(true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please type "DELETE ALL" to confirm'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('DELETE ALL DATA'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isClearing = true;
      _resultMessage = null;
      _deletedUsers = 0;
      _deletedNotices = 0;
      _deletedGalleries = 0;
      _deletedMedia = 0;
      _deletedVerificationCodes = 0;
      _deletedFiles = 0;
    });

    try {
      final firestore = FirebaseService.firestore;
      final currentUser = FirebaseService.currentUser;
      
      // Clear users collection (except current super admin)
      if (_clearUsers) {
        final usersSnapshot = await firestore.collection('users').get();
        for (var doc in usersSnapshot.docs) {
          // Skip the current super admin user
          if (currentUser != null && doc.id == currentUser.uid) {
            print('Skipping current super admin: ${currentUser.email}');
            continue;
          }
          
          await doc.reference.delete();
          _deletedUsers++;
          setState(() {}); // Update UI with progress
        }
      }

      // Clear notices collection
      if (_clearNotices) {
        final noticesSnapshot = await firestore.collection('notices').get();
        for (var doc in noticesSnapshot.docs) {
          await doc.reference.delete();
          _deletedNotices++;
          setState(() {});
        }
      }

      // Clear galleries and their media subcollections
      if (_clearGalleries) {
        final galleriesSnapshot = await firestore.collection('galleries').get();
        for (var galleryDoc in galleriesSnapshot.docs) {
          // Delete media subcollection first
          final mediaSnapshot = await galleryDoc.reference
              .collection('media')
              .get();
          for (var mediaDoc in mediaSnapshot.docs) {
            await mediaDoc.reference.delete();
            _deletedMedia++;
            setState(() {});
          }
          
          // Delete gallery document
          await galleryDoc.reference.delete();
          _deletedGalleries++;
          setState(() {});
        }
      }

      // Clear verification codes
      if (_clearVerificationCodes) {
        final codesSnapshot = await firestore.collection('verificationCodes').get();
        for (var doc in codesSnapshot.docs) {
          await doc.reference.delete();
          _deletedVerificationCodes++;
          setState(() {});
        }
      }

      // Clear Firebase Storage
      if (_clearStorage) {
        await _clearFirebaseStorage();
      }

      setState(() {
        _isClearing = false;
        _resultMessage = 
            '✅ Data cleared successfully!\n\n'
            'Users deleted: $_deletedUsers\n'
            'Notices deleted: $_deletedNotices\n'
            'Galleries deleted: $_deletedGalleries\n'
            'Media items deleted: $_deletedMedia\n'
            'Verification codes deleted: $_deletedVerificationCodes\n'
            '${_clearStorage ? 'Storage files deleted: $_deletedFiles\n' : ''}'
            '\nAll selected data has been permanently removed.';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All data cleared successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isClearing = false;
        _resultMessage = '❌ Error: ${e.toString()}';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error clearing data: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  String _confirmationText = '';

  Future<void> _clearFirebaseStorage() async {
    try {
      final storage = FirebaseStorage.instance;
      
      // Clear profile pictures
      await _deleteStorageFolder(storage.ref('profile_pictures'));
      
      // Clear notice banners
      await _deleteStorageFolder(storage.ref('notice_banners'));
      
      // Clear gallery covers
      await _deleteStorageFolder(storage.ref('gallery_covers'));
      
      // Clear gallery media
      await _deleteStorageFolder(storage.ref('gallery_media'));
      
    } catch (e) {
      print('Error clearing storage: $e');
      // Continue even if storage deletion fails
    }
  }

  Future<void> _deleteStorageFolder(Reference folderRef) async {
    try {
      final listResult = await folderRef.listAll();
      
      // Delete all files in the folder
      for (var fileRef in listResult.items) {
        await fileRef.delete();
        _deletedFiles++;
        setState(() {});
      }
      
      // Recursively delete subfolders
      for (var subfolderRef in listResult.prefixes) {
        await _deleteStorageFolder(subfolderRef);
      }
    } catch (e) {
      print('Error deleting folder ${folderRef.fullPath}: $e');
      // Continue even if some files can't be deleted
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRole) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Clear All Data'),
          backgroundColor: Colors.red.shade700,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Only superadmin can access this screen
    if (_currentUserRole != UserRole.superAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Clear All Data'),
          backgroundColor: Colors.red.shade700,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'Access Denied',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Only Super Admins can access this feature',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clear All Data'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.red.shade50, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Warning Card
              Card(
                color: Colors.red.shade50,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.red.shade200, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.red.shade700,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '⚠️ DANGER ZONE',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red.shade900,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'This feature permanently deletes data from the database and storage. '
                        'This operation CANNOT be undone. Make sure you have a backup before proceeding.',
                        style: TextStyle(
                          color: Colors.red.shade900,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Selection Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.checklist,
                            color: Colors.blue.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Select Data to Clear',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Database Collections
                      Text(
                        'Database Collections:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      CheckboxListTile(
                        title: const Text('Users'),
                        subtitle: const Text('All user profiles (your account will be preserved)'),
                        value: _clearUsers,
                        onChanged: _isClearing ? null : (value) {
                          setState(() {
                            _clearUsers = value ?? true;
                          });
                        },
                        secondary: Icon(Icons.people, color: Colors.blue.shade600),
                      ),
                      
                      CheckboxListTile(
                        title: const Text('Notices'),
                        subtitle: const Text('All announcements and notices'),
                        value: _clearNotices,
                        onChanged: _isClearing ? null : (value) {
                          setState(() {
                            _clearNotices = value ?? true;
                          });
                        },
                        secondary: Icon(Icons.campaign, color: Colors.blue.shade600),
                      ),
                      
                      CheckboxListTile(
                        title: const Text('Galleries & Media'),
                        subtitle: const Text('All photo galleries and media items'),
                        value: _clearGalleries,
                        onChanged: _isClearing ? null : (value) {
                          setState(() {
                            _clearGalleries = value ?? true;
                          });
                        },
                        secondary: Icon(Icons.photo_library, color: Colors.blue.shade600),
                      ),
                      
                      CheckboxListTile(
                        title: const Text('Verification Codes'),
                        subtitle: const Text('All email verification codes'),
                        value: _clearVerificationCodes,
                        onChanged: _isClearing ? null : (value) {
                          setState(() {
                            _clearVerificationCodes = value ?? true;
                          });
                        },
                        secondary: Icon(Icons.verified_user, color: Colors.green.shade600),
                      ),

                      const Divider(height: 32),

                      // Storage
                      Text(
                        'Storage:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      CheckboxListTile(
                        title: const Text('All Files'),
                        subtitle: const Text(
                          'Profile pictures, notice banners, gallery covers, and media files',
                        ),
                        value: _clearStorage,
                        onChanged: _isClearing ? null : (value) {
                          setState(() {
                            _clearStorage = value ?? false;
                          });
                        },
                        secondary: Icon(Icons.storage, color: Colors.orange.shade600),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Clear Button
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isClearing || 
                      (!_clearUsers && !_clearNotices && !_clearGalleries && 
                       !_clearVerificationCodes && !_clearStorage)
                      ? null 
                      : _clearAllData,
                  icon: _isClearing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.delete_forever, size: 28),
                  label: Text(
                    _isClearing ? 'Clearing Data...' : 'Clear Selected Data',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              
              if (_isClearing) ...[
                const SizedBox(height: 24),
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.blue.shade600,
                                strokeWidth: 3,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Clearing in progress...',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.blue.shade900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_deletedUsers > 0)
                          _buildProgressItem('Users deleted', _deletedUsers),
                        if (_deletedNotices > 0)
                          _buildProgressItem('Notices deleted', _deletedNotices),
                        if (_deletedGalleries > 0)
                          _buildProgressItem('Galleries deleted', _deletedGalleries),
                        if (_deletedMedia > 0)
                          _buildProgressItem('Media items deleted', _deletedMedia),
                        if (_deletedVerificationCodes > 0)
                          _buildProgressItem('Verification codes deleted', _deletedVerificationCodes),
                        if (_deletedFiles > 0)
                          _buildProgressItem('Storage files deleted', _deletedFiles),
                      ],
                    ),
                  ),
                ),
              ],

              // Result Message
              if (_resultMessage != null) ...[
                const SizedBox(height: 24),
                Card(
                  elevation: 2,
                  color: _resultMessage!.startsWith('❌')
                      ? Colors.red.shade50
                      : Colors.green.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: _resultMessage!.startsWith('❌')
                          ? Colors.red.shade200
                          : Colors.green.shade200,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _resultMessage!.startsWith('❌')
                              ? Icons.error_outline
                              : Icons.check_circle_outline,
                          color: _resultMessage!.startsWith('❌')
                              ? Colors.red.shade700
                              : Colors.green.shade700,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _resultMessage!,
                            style: TextStyle(
                              color: _resultMessage!.startsWith('❌')
                                  ? Colors.red.shade900
                                  : Colors.green.shade900,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Info Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.blue.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Important Information',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildInfoItem(
                        '⚠️ This operation is IRREVERSIBLE',
                        Colors.red.shade600,
                      ),
                      _buildInfoItem(
                        '�️ Your super admin account will be preserved',
                        Colors.green.shade600,
                      ),
                      _buildInfoItem(
                        '�💾 Always create a backup before clearing data',
                        Colors.orange.shade600,
                      ),
                      _buildInfoItem(
                        '🔒 Only Super Admins can perform this operation',
                        Colors.blue.shade600,
                      ),
                      _buildInfoItem(
                        '📊 Real-time progress is shown during deletion',
                        Colors.green.shade600,
                      ),
                      _buildInfoItem(
                        '🗂️ Storage deletion includes all uploaded files',
                        Colors.purple.shade600,
                      ),
                      _buildInfoItem(
                        '⏱️ Large datasets may take several minutes to clear',
                        Colors.teal.shade600,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressItem(String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 14,
            ),
          ),
          Text(
            count.toString(),
            style: TextStyle(
              color: Colors.blue.shade900,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
