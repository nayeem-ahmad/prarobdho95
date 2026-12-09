import 'package:flutter/material.dart';
import '../services/firebase_service.dart';

/// Debug screen to check and update user role
/// Use this temporarily to verify/fix admin access
class DebugRoleScreen extends StatefulWidget {
  const DebugRoleScreen({super.key});

  @override
  State<DebugRoleScreen> createState() => _DebugRoleScreenState();
}

class _DebugRoleScreenState extends State<DebugRoleScreen> {
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final currentUser = FirebaseService.currentUser;
      if (currentUser == null) {
        throw Exception('No user logged in');
      }

      final doc = await FirebaseService.firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();

      setState(() {
        _userData = doc.data();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _updateRole(String newRole) async {
    try {
      final currentUser = FirebaseService.currentUser;
      if (currentUser == null) {
        throw Exception('No user logged in');
      }

      await FirebaseService.firestore
          .collection('users')
          .doc(currentUser.uid)
          .update({'role': newRole});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Role updated to: $newRole'),
            backgroundColor: Colors.green,
          ),
        );
        _loadUserData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating role: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug: Check Role'),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error: $_error'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadUserData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Current Auth User
                      Card(
                        color: Colors.blue.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Firebase Auth User',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _InfoRow(
                                label: 'UID',
                                value: currentUser?.uid ?? 'N/A',
                              ),
                              _InfoRow(
                                label: 'Email',
                                value: currentUser?.email ?? 'N/A',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Firestore User Data
                      Card(
                        color: _userData?['role'] != null
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Firestore User Document',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_userData == null)
                                const Text(
                                  'User document does not exist!',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              else ...[
                                _InfoRow(
                                  label: 'Display Name',
                                  value: _userData?['displayName'] ?? 'N/A',
                                ),
                                _InfoRow(
                                  label: 'Email',
                                  value: _userData?['email'] ?? 'N/A',
                                ),
                                _InfoRow(
                                  label: 'Group',
                                  value: _userData?['group'] ?? 'N/A',
                                ),
                                const SizedBox(height: 8),
                                const Divider(),
                                const SizedBox(height: 8),
                                _InfoRow(
                                  label: 'Current Role',
                                  value: _userData?['role']?.toString() ??
                                      'NOT SET (defaults to member)',
                                  valueStyle: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _userData?['role'] != null
                                        ? Colors.green.shade900
                                        : Colors.red.shade900,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Role Explanation
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Role Requirements',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _RoleInfo(
                                role: 'superAdmin',
                                description: 'Full access to everything',
                                canSendNotifications: true,
                              ),
                              const SizedBox(height: 8),
                              _RoleInfo(
                                role: 'admin',
                                description: 'Can manage members and send notifications',
                                canSendNotifications: true,
                              ),
                              const SizedBox(height: 8),
                              _RoleInfo(
                                role: 'groupAdmin',
                                description: 'Can manage their group members',
                                canSendNotifications: false,
                              ),
                              const SizedBox(height: 8),
                              _RoleInfo(
                                role: 'member',
                                description: 'Regular member (default)',
                                canSendNotifications: false,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Quick Fix Buttons
                      if (_userData?['role'] == null ||
                          !['admin', 'superAdmin', 'superadmin']
                              .contains(_userData?['role']))
                        Card(
                          color: Colors.amber.shade50,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.warning, color: Colors.orange),
                                    SizedBox(width: 8),
                                    Text(
                                      'Quick Fix',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Your account needs admin role to send notifications. Click below to set it:',
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _updateRole('superAdmin'),
                                        icon: const Icon(Icons.admin_panel_settings),
                                        label: const Text('Set as Super Admin'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.purple,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.all(12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _updateRole('admin'),
                                        icon: const Icon(Icons.manage_accounts),
                                        label: const Text('Set as Admin'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blue,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.all(12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? valueStyle;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: valueStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleInfo extends StatelessWidget {
  final String role;
  final String description;
  final bool canSendNotifications;

  const _RoleInfo({
    required this.role,
    required this.description,
    required this.canSendNotifications,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          canSendNotifications ? Icons.check_circle : Icons.cancel,
          color: canSendNotifications ? Colors.green : Colors.grey,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                role,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
