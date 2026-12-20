import 'package:flutter/material.dart';
import '../app_navigator.dart';
import '../models/admin_tool.dart';
import '../models/feedback.dart';
import '../models/join_request.dart';
import '../models/user_role.dart';
import '../services/feedback_service.dart';
import '../services/firebase_service.dart';
import '../services/membership_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_paths.dart';
import '../utils/directory_export.dart';
import '../utils/directory_file_saver.dart';
import '../utils/responsive_utils.dart';
import '../widgets/admin_web_inbox.dart';
import '../widgets/directory_export_dialog.dart';
import 'app_settings_screen.dart';
import 'compose_notification_screen.dart';
import 'debug_role_screen.dart';
import 'edit_home_screen.dart';
import 'manage_galleries_screen.dart';
import 'manage_members_screen.dart';
import 'manage_notices_screen.dart';
import 'pending_approvals_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({
    super.key,
    this.role,
    this.group,
    this.pendingRequests,
    this.openFeedback,
    this.useWebInbox,
    this.onApprove,
    this.onReject,
    this.onMarkDone,
    this.onOpenTool,
    this.onOpenFeedback,
    this.onExportDirectory,
  });

  final UserRole? role;
  final String? group;
  final List<JoinRequest>? pendingRequests;
  final List<FeedbackItem>? openFeedback;
  final bool? useWebInbox;
  final Future<void> Function(String uid)? onApprove;
  final Future<void> Function(String uid, {String? reason})? onReject;
  final Future<void> Function(String id)? onMarkDone;
  final ValueChanged<AdminTool>? onOpenTool;
  final ValueChanged<String>? onOpenFeedback;
  final Future<void> Function(DirectoryExportFormat format)? onExportDirectory;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  UserRole? _currentUserRole;
  String? _currentUserGroup;
  bool _isLoadingRole = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    if (widget.role != null) {
      _currentUserRole = widget.role;
      _currentUserGroup = widget.group;
      _isLoadingRole = false;
    } else {
      _loadUserRole();
    }
  }

  Future<void> _loadUserRole() async {
    final user = FirebaseService.currentUser;
    if (user != null) {
      final role = await RoleService.getUserRole(user.uid);
      final group = await RoleService.getUserGroup(user.uid);
      setState(() {
        _currentUserRole = role;
        _currentUserGroup = group;
        _isLoadingRole = false;
      });
    }
  }

  bool _useWebInbox(BuildContext context) =>
      widget.useWebInbox ?? ResponsiveUtils.useWebLayout(context);

  Future<void> _approve(String uid) async {
    if (widget.onApprove != null) {
      await widget.onApprove!(uid);
      return;
    }
    await MembershipService.approve(uid);
  }

  Future<void> _reject(String uid, {String? reason}) async {
    if (widget.onReject != null) {
      await widget.onReject!(uid, reason: reason);
      return;
    }
    await MembershipService.reject(uid, reason: reason);
  }

  Future<void> _markDone(String id) async {
    if (widget.onMarkDone != null) {
      await widget.onMarkDone!(id);
      return;
    }
    final user = FirebaseService.currentUser;
    await FeedbackService.markDone(
      feedbackId: id,
      uid: user?.uid ?? '',
      name: user?.displayName ?? user?.email ?? 'Admin',
    );
  }

  void _openFeedback(String id) {
    if (widget.onOpenFeedback != null) {
      widget.onOpenFeedback!(id);
      return;
    }
    AppNavigator.go(AppPaths.feedback);
  }

  Future<void> _exportDirectory() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final format = await showDirectoryExportDialog(context);
      if (!mounted || format == null) return;
      if (widget.onExportDirectory != null) {
        await widget.onExportDirectory!(format);
        return;
      }

      final snap = await FirebaseService.firestore.collection('users').get();
      final members = DirectoryExport.select(
        snap.docs.map((doc) => doc.data()),
      );
      final file = DirectoryExport.build(
        members,
        format,
        now: DateTime.now(),
      );
      await DirectoryFileSaver.save(
        filename: file.filename,
        bytes: file.bytes,
        mimeType: file.mimeType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported ${members.length} members')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  void _openTool(AdminTool tool) {
    if (widget.onOpenTool != null) {
      widget.onOpenTool!(tool);
      return;
    }
    switch (tool) {
      case AdminTool.members:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ManageMembersScreen()),
        );
      case AdminTool.home:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EditHomeScreen()),
        );
      case AdminTool.notices:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ManageNoticesScreen()),
        );
      case AdminTool.albums:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ManageGalleriesScreen()),
        );
      case AdminTool.notifications:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ComposeNotificationScreen(),
          ),
        );
      case AdminTool.settings:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
        );
      case AdminTool.exportDirectory:
        _exportDirectory();
      case AdminTool.importCsv:
        Navigator.of(context).pushNamed('/admin-import');
      case AdminTool.clearData:
        Navigator.of(context).pushNamed('/clear-data');
    }
  }

  Widget _inbox({
    required UserRole role,
    required List<JoinRequest> pending,
    required List<FeedbackItem> feedback,
  }) {
    return AdminWebInbox(
      role: role,
      group: _currentUserGroup,
      pendingRequests: pending,
      openFeedback: feedback,
      onApprove: _approve,
      onReject: (uid) => _reject(uid),
      onMarkDone: _markDone,
      onOpenTool: _openTool,
      onOpenFeedback: _openFeedback,
    );
  }

  Widget _webBody(UserRole role) {
    final injectedPending = widget.pendingRequests;
    final injectedFeedback = widget.openFeedback;
    if (injectedPending != null && injectedFeedback != null) {
      return _inbox(
        role: role,
        pending: injectedPending,
        feedback: injectedFeedback,
      );
    }
    return StreamBuilder<List<JoinRequest>>(
      stream: MembershipService.watchPendingRequests(),
      builder: (context, pendingSnap) {
        return StreamBuilder<List<FeedbackItem>>(
          stream: FeedbackService.watchAll(),
          builder: (context, feedbackSnap) {
            return _inbox(
              role: role,
              pending: injectedPending ?? pendingSnap.data ?? const [],
              feedback: injectedFeedback ?? feedbackSnap.data ?? const [],
            );
          },
        );
      },
    );
  }

  Widget _approvalsSquare(double width, int count) {
    final label = count > 0 ? 'Approvals ($count)' : 'Approvals';
    return _buildSquareButton(
      icon: Icons.how_to_reg,
      label: label,
      color: Theme.of(context).colorScheme.primary,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const PendingApprovalsScreen(),
          ),
        );
      },
      width: width,
    );
  }

  Widget _buildApprovalsButton(double width) {
    final injected = widget.pendingRequests;
    if (injected != null) {
      return _approvalsSquare(width, injected.length);
    }
    return StreamBuilder<int>(
      stream: MembershipService.watchPendingCount(),
      builder: (context, snapshot) {
        return _approvalsSquare(width, snapshot.data ?? 0);
      },
    );
  }

  Widget _buildSquareButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required double width,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: width,
        height: width, // Square shape
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 36,
              color: Colors.white,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    
    if (_isLoadingRole) {
      if (_useWebInbox(context)) {
        return const Scaffold(
          backgroundColor: AppTheme.primaryLighter,
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Back',
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.bug_report),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DebugRoleScreen(),
                  ),
                );
              },
              tooltip: 'Debug Role',
            ),
          ],
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isSuperAdmin = _currentUserRole == UserRole.superAdmin;
    final isAdmin = _currentUserRole == UserRole.admin || isSuperAdmin;
    final isGroupAdmin = _currentUserRole == UserRole.groupAdmin;

    if (_useWebInbox(context)) {
      return Scaffold(
        backgroundColor: AppTheme.primaryLighter,
        body: _webBody(_currentUserRole ?? UserRole.member),
      );
    }

    String getManageMembersTitle() {
      if (isSuperAdmin || isAdmin) {
        return 'Manage All Members';
      } else if (isGroupAdmin) {
        return 'Manage Group ${_currentUserGroup ?? ''} Members';
      }
      return 'Manage Members';
    }

    String getManageMembersDescription() {
      if (isSuperAdmin) {
        return 'Add new members, edit existing member information, delete members, and assign roles (Super Admin, Admin, Group Admin).';
      } else if (isAdmin) {
        return 'Add new members, edit existing member information, and delete members from the directory.';
      } else if (isGroupAdmin) {
        return 'Add new members to Group ${_currentUserGroup ?? ''}, edit member information, and delete members in your group.';
      }
      return 'Manage members in the directory.';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back',
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colorScheme.surfaceContainerLow, colorScheme.surface],
          ),
        ),
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Quick Actions Card - All buttons at the top
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings,
                          color: colorScheme.primary,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Admin Actions',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (_currentUserRole != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _currentUserRole == UserRole.superAdmin
                                  ? Icons.admin_panel_settings
                                  : _currentUserRole == UserRole.admin
                                  ? Icons.manage_accounts
                                  : Icons.supervisor_account,
                              color: colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Your Role: ${_currentUserRole!.displayName}',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (_currentUserGroup != null &&
                                      _currentUserGroup!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Group ${_currentUserGroup}',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    
                    // All Action Buttons in Grid
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final buttonWidth = (constraints.maxWidth - 24) / 3; // 3 buttons per row with spacing
                        
                        // Build list of buttons based on role
                        List<Widget> buttons = [
                          _buildSquareButton(
                            icon: Icons.people,
                            label: isGroupAdmin ? 'Members' : 'Members',
                            color: colorScheme.primary,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ManageMembersScreen(),
                                ),
                              );
                            },
                            width: buttonWidth,
                          ),
                        ];
                        
                        if (isAdmin || isSuperAdmin) {
                          buttons.addAll([
                            _buildApprovalsButton(buttonWidth),
                            _buildSquareButton(
                              icon: Icons.home_work_outlined,
                              label: 'Home',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const EditHomeScreen(),
                                  ),
                                );
                              },
                              width: buttonWidth,
                            ),
                            _buildSquareButton(
                              icon: Icons.settings,
                              label: 'Settings',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const AppSettingsScreen(),
                                  ),
                                );
                              },
                              width: buttonWidth,
                            ),
                            _buildSquareButton(
                              icon: Icons.notifications_active,
                              label: 'Notifications',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const ComposeNotificationScreen(),
                                  ),
                                );
                              },
                              width: buttonWidth,
                            ),
                            _buildSquareButton(
                              icon: Icons.campaign,
                              label: 'Notices',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const ManageNoticesScreen(),
                                  ),
                                );
                              },
                              width: buttonWidth,
                            ),
                            _buildSquareButton(
                              icon: Icons.photo_library,
                              label: 'Albums',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const ManageGalleriesScreen(),
                                  ),
                                );
                              },
                              width: buttonWidth,
                            ),
                            _buildSquareButton(
                              icon: Icons.download,
                              label: 'Export Directory',
                              color: colorScheme.primary,
                              onTap: () => _openTool(AdminTool.exportDirectory),
                              width: buttonWidth,
                            ),
                          ]);
                        }
                        
                        if (isSuperAdmin) {
                          buttons.addAll([
                            _buildSquareButton(
                              icon: Icons.upload_file,
                              label: 'Import CSV',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.of(context).pushNamed('/admin-import');
                              },
                              width: buttonWidth,
                            ),
                            _buildSquareButton(
                              icon: Icons.delete_forever,
                              label: 'Clear Data',
                              color: colorScheme.primary,
                              onTap: () {
                                Navigator.of(context).pushNamed('/clear-data');
                              },
                              width: buttonWidth,
                            ),
                          ]);
                        }
                        
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: buttons,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            
            // Details Section Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                'Details',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Manage Members Details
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
                          Icons.people,
                          color: Colors.green.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            getManageMembersTitle(),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      getManageMembersDescription(),
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (isAdmin || isSuperAdmin) ...[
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
                            Icons.how_to_reg,
                            color: Colors.brown.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pending approvals',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'New members submit their student ID, name, and department. Approve them here before they can use the portal.',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Send Notifications Details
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
                            Icons.notifications_active,
                            color: Colors.orange.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Send Notifications',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Send instant notifications to all members, specific groups, or individual members. Keep everyone informed about important updates, events, and announcements.',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Manage Notices Details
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
                            Icons.campaign_outlined,
                            color: AppTheme.primaryColor,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Manage Notices',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Create announcements, publish event updates, and keep members informed with timely notices.',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Manage Albums Details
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
                            Icons.photo_library_outlined,
                            color: Colors.teal.shade600,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Manage Albums',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Create photo albums, manage member contributions, and collect photos and videos together.',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            if (isSuperAdmin) ...[
              // Import Members Details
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
                            Icons.upload_file,
                            color: Colors.indigo.shade600,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Import Members from CSV',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Bulk import member data from a CSV file. This is useful for initially populating the directory or adding multiple members at once. The CSV file should contain columns for all member fields.',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Clear All Data Details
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
                            Icons.delete_forever,
                            color: Colors.red.shade700,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Clear All Data',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Remove all data from the system including members, notices, galleries, and photos. This action is irreversible and should be used with extreme caution. Your super admin account will be preserved.',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber,
                              color: Colors.red.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Warning: This action cannot be undone!',
                                style: TextStyle(
                                  color: Colors.red.shade900,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
