import 'package:flutter/material.dart';

import '../models/join_request.dart';
import '../services/membership_service.dart';
import '../theme/app_theme.dart';

class PendingApprovalsScreen extends StatelessWidget {
  const PendingApprovalsScreen({
    super.key,
    this.requests,
    this.onApprove,
    this.onReject,
  });

  final List<JoinRequest>? requests;
  final Future<void> Function(String uid)? onApprove;
  final Future<void> Function(String uid, {String? reason})? onReject;

  Future<void> _approve(String uid) async {
    if (onApprove != null) {
      await onApprove!(uid);
      return;
    }
    await MembershipService.approve(uid);
  }

  Future<void> _reject(String uid, {String? reason}) async {
    if (onReject != null) {
      await onReject!(uid, reason: reason);
      return;
    }
    await MembershipService.reject(uid, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    if (requests != null) {
      return _Scaffold(requests: requests!, onApprove: _approve, onReject: _reject);
    }

    return StreamBuilder<List<JoinRequest>>(
      stream: MembershipService.watchPendingRequests(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Pending approvals')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Pending approvals')),
            body: Center(child: Text('Could not load requests: ${snapshot.error}')),
          );
        }
        return _Scaffold(
          requests: snapshot.data ?? const [],
          onApprove: _approve,
          onReject: _reject,
        );
      },
    );
  }
}

class _Scaffold extends StatelessWidget {
  const _Scaffold({
    required this.requests,
    required this.onApprove,
    required this.onReject,
  });

  final List<JoinRequest> requests;
  final Future<void> Function(String uid) onApprove;
  final Future<void> Function(String uid, {String? reason}) onReject;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pending approvals')),
      backgroundColor: AppTheme.primaryLighter,
      body: requests.isEmpty
          ? const Center(
              child: Text('No pending requests'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final request = requests[index];
                return _RequestCard(
                  request: request,
                  onApprove: () => onApprove(request.uid),
                  onReject: () => onReject(request.uid),
                );
              },
            ),
    );
  }
}

class _RequestCard extends StatefulWidget {
  const _RequestCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  final JoinRequest request;
  final Future<void> Function() onApprove;
  final Future<void> Function() onReject;

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update request: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request.displayName.isEmpty ? 'Unnamed member' : request.displayName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(request.email, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Text('Student ID  ${request.studentId}'),
            Text('Department  ${request.department}'),
            if (request.matchedDirectory) ...[
              const SizedBox(height: 8),
              Text(
                'Directory match',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _run(widget.onApprove),
                  child: const Text('Approve'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _busy ? null : () => _run(widget.onReject),
                  child: const Text('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
