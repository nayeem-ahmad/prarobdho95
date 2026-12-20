import 'package:flutter/material.dart';

import '../app_navigator.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_paths.dart';
import 'member_form_screen.dart';

class AdminMemberFormLoader extends StatefulWidget {
  const AdminMemberFormLoader({super.key, required this.userId});

  final String userId;

  @override
  State<AdminMemberFormLoader> createState() => _AdminMemberFormLoaderState();
}

class _AdminMemberFormLoaderState extends State<AdminMemberFormLoader> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _missingReported = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final snap = await FirebaseService.getUserProfile(widget.userId);
    if (!mounted) return;
    final data = snap.data() as Map<String, dynamic>?;
    setState(() {
      _data = snap.exists ? data : null;
      _loading = false;
    });
    if (!snap.exists) {
      _reportMissing();
    }
  }

  void _reportMissing() {
    if (_missingReported) return;
    _missingReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This member is no longer available.')),
      );
      AppNavigator.replace(AppPaths.adminMembers);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryLighter,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final data = _data;
    if (data == null) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryLighter,
        body: SizedBox.shrink(),
      );
    }
    return MemberFormScreen(userId: widget.userId, userData: data);
  }
}
