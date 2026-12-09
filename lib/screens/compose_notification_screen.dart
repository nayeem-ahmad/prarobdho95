import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';

class ComposeNotificationScreen extends StatefulWidget {
  const ComposeNotificationScreen({super.key});

  @override
  State<ComposeNotificationScreen> createState() =>
      _ComposeNotificationScreenState();
}

class _ComposeNotificationScreenState extends State<ComposeNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  NotificationType _selectedType = NotificationType.announcement;
  NotificationTargetType _selectedTargetType = NotificationTargetType.all;
  
  // For group targeting
  final Set<String> _selectedGroups = {};
  final List<String> _availableGroups = ['A', 'B', 'C', 'D'];
  
  // For individual targeting
  final Set<String> _selectedUserIds = {};
  List<Map<String, dynamic>> _allUsers = [];
  bool _isLoadingUsers = false;

  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final snapshot = await FirebaseService.firestore
          .collection('users')
          .orderBy('displayName')
          .get();

      setState(() {
        _allUsers = snapshot.docs
            .map((doc) => {
                  'uid': doc.id,
                  'displayName': doc.data()['displayName'] ?? 'Unknown',
                  'email': doc.data()['email'] ?? '',
                  'group': doc.data()['group'] ?? '',
                })
            .toList();
        _isLoadingUsers = false;
      });
    } catch (e) {
      setState(() => _isLoadingUsers = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading users: $e')),
        );
      }
    }
  }

  Future<void> _sendNotification() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate target selection
    if (_selectedTargetType == NotificationTargetType.group &&
        _selectedGroups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one group')),
      );
      return;
    }

    if (_selectedTargetType == NotificationTargetType.individual &&
        _selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one member')),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      final currentUser = FirebaseService.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Get current user's display name and role
      final userDoc = await FirebaseService.firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();
      
      if (!userDoc.exists) {
        throw Exception('User profile not found. Please contact support.');
      }
      
      final userData = userDoc.data();
      final displayName = userData?['displayName'] ?? 'Admin';
      final userRole = userData?['role'] ?? 'member';
      
      print('Current user role: $userRole');
      
      // Check if user has admin privileges
      if (!['admin', 'superAdmin', 'superadmin'].contains(userRole)) {
        throw Exception('You do not have permission to send notifications. Your role: $userRole');
      }

      await NotificationService.sendNotification(
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        type: _selectedType,
        targetType: _selectedTargetType,
        targetGroups: _selectedGroups.toList(),
        targetUserIds: _selectedUserIds.toList(),
        createdByUid: currentUser.uid,
        createdByName: displayName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isSending = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Widget _buildGroupSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Groups',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableGroups.map((group) {
                final isSelected = _selectedGroups.contains(group);
                return FilterChip(
                  label: Text('Group $group'),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedGroups.add(group);
                      } else {
                        _selectedGroups.remove(group);
                      }
                    });
                  },
                  selectedColor: Colors.blue.shade100,
                  checkmarkColor: Colors.blue.shade700,
                );
              }).toList(),
            ),
            if (_selectedGroups.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${_selectedGroups.length} group(s) selected',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUserSelector() {
    if (_isLoadingUsers) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Members',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      if (_selectedUserIds.length == _allUsers.length) {
                        _selectedUserIds.clear();
                      } else {
                        _selectedUserIds.addAll(
                          _allUsers.map((u) => u['uid'] as String),
                        );
                      }
                    });
                  },
                  child: Text(
                    _selectedUserIds.length == _allUsers.length
                        ? 'Deselect All'
                        : 'Select All',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _allUsers.length,
                itemBuilder: (context, index) {
                  final user = _allUsers[index];
                  final uid = user['uid'] as String;
                  final isSelected = _selectedUserIds.contains(uid);

                  return CheckboxListTile(
                    dense: true,
                    value: isSelected,
                    onChanged: (selected) {
                      setState(() {
                        if (selected == true) {
                          _selectedUserIds.add(uid);
                        } else {
                          _selectedUserIds.remove(uid);
                        }
                      });
                    },
                    title: Text(user['displayName'] as String),
                    subtitle: Text(
                      'Group ${user['group']} • ${user['email']}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                },
              ),
            ),
            if (_selectedUserIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${_selectedUserIds.length} member(s) selected',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Notification'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Notification Type
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notification Type',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<NotificationType>(
                        value: _selectedType,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: NotificationType.values.map((type) {
                          IconData icon;
                          switch (type) {
                            case NotificationType.announcement:
                              icon = Icons.campaign;
                              break;
                            case NotificationType.event:
                              icon = Icons.event;
                              break;
                            case NotificationType.gallery:
                              icon = Icons.photo_library;
                              break;
                            case NotificationType.member:
                              icon = Icons.person;
                              break;
                            case NotificationType.system:
                              icon = Icons.info;
                              break;
                          }
                          return DropdownMenuItem(
                            value: type,
                            child: Row(
                              children: [
                                Icon(icon, size: 20),
                                const SizedBox(width: 8),
                                Text(type.name.toUpperCase()),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedType = value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title *',
                      hintText: 'Enter notification title',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 100,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Title is required';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Body
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextFormField(
                    controller: _bodyController,
                    decoration: const InputDecoration(
                      labelText: 'Message *',
                      hintText: 'Enter notification message',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 5,
                    maxLength: 500,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Message is required';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Target Type
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Send To',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...NotificationTargetType.values.map((targetType) {
                        IconData icon;
                        String label;
                        String description;
                        switch (targetType) {
                          case NotificationTargetType.all:
                            icon = Icons.groups;
                            label = 'All Members';
                            description = 'Send to everyone';
                            break;
                          case NotificationTargetType.group:
                            icon = Icons.group;
                            label = 'Specific Groups';
                            description = 'Send to selected groups';
                            break;
                          case NotificationTargetType.individual:
                            icon = Icons.person;
                            label = 'Specific Members';
                            description = 'Send to selected individuals';
                            break;
                        }
                        return RadioListTile<NotificationTargetType>(
                          value: targetType,
                          groupValue: _selectedTargetType,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedTargetType = value;
                                // Clear selections when changing target type
                                _selectedGroups.clear();
                                _selectedUserIds.clear();
                              });
                            }
                          },
                          title: Row(
                            children: [
                              Icon(icon, size: 20),
                              const SizedBox(width: 8),
                              Text(label),
                            ],
                          ),
                          subtitle: Text(description),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Target Selection
              if (_selectedTargetType == NotificationTargetType.group)
                _buildGroupSelector(),
              if (_selectedTargetType == NotificationTargetType.individual)
                _buildUserSelector(),
              
              const SizedBox(height: 24),

              // Send Button
              ElevatedButton.icon(
                onPressed: _isSending ? null : _sendNotification,
                icon: _isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(_isSending ? 'Sending...' : 'Send Notification'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
