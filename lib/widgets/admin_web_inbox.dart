import 'package:flutter/material.dart';

import '../models/admin_tool.dart';
import '../models/feedback.dart';
import '../models/join_request.dart';
import '../models/user_role.dart';
import '../theme/app_theme.dart';

class AdminWebInbox extends StatelessWidget {
  const AdminWebInbox({
    super.key,
    required this.role,
    this.group,
    required this.pendingRequests,
    required this.openFeedback,
    required this.onApprove,
    required this.onReject,
    required this.onMarkDone,
    required this.onOpenTool,
    this.onOpenFeedback,
  });

  final UserRole role;
  final String? group;
  final List<JoinRequest> pendingRequests;
  final List<FeedbackItem> openFeedback;
  final Future<void> Function(String uid) onApprove;
  final Future<void> Function(String uid) onReject;
  final Future<void> Function(String id) onMarkDone;
  final ValueChanged<AdminTool> onOpenTool;
  final ValueChanged<String>? onOpenFeedback;

  List<FeedbackItem> get _openItems =>
      openFeedback.where((item) => item.isOpen).toList();

  bool get _showInbox =>
      role == UserRole.admin || role == UserRole.superAdmin;

  @override
  Widget build(BuildContext context) {
    final chips = AdminTool.chipsFor(role);
    return SingleChildScrollView(
      key: const Key('admin-web-inbox'),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            role.displayName,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (group != null && group!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Group $group',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tool in chips) _ChipButton(tool: tool, onTap: onOpenTool),
            ],
          ),
          if (_showInbox) ...[
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 720;
                final approvals = _ApprovalsColumn(
                  requests: pendingRequests,
                  onApprove: onApprove,
                  onReject: onReject,
                );
                final feedback = _FeedbackColumn(
                  items: _openItems,
                  onMarkDone: onMarkDone,
                  onOpenFeedback: onOpenFeedback,
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      approvals,
                      const SizedBox(height: 12),
                      feedback,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: approvals),
                    const SizedBox(width: 12),
                    Expanded(flex: 5, child: feedback),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({required this.tool, required this.onTap});

  final AdminTool tool;
  final ValueChanged<AdminTool> onTap;

  @override
  Widget build(BuildContext context) {
    final danger = tool == AdminTool.clearData;
    return ActionChip(
      key: Key('admin-chip-${tool.name}'),
      label: Text(tool.label),
      onPressed: () => onTap(tool),
      backgroundColor: danger ? const Color(0xFFFDF6F5) : Colors.white,
      side: BorderSide(
        color: danger ? const Color(0xFFE8C4C0) : const Color(0xFFEADFD6),
      ),
      labelStyle: TextStyle(
        color: danger ? AppTheme.insightBlood : const Color(0xFF5C463C),
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _ApprovalsColumn extends StatelessWidget {
  const _ApprovalsColumn({
    required this.requests,
    required this.onApprove,
    required this.onReject,
  });

  final List<JoinRequest> requests;
  final Future<void> Function(String uid) onApprove;
  final Future<void> Function(String uid) onReject;

  @override
  Widget build(BuildContext context) {
    return _InboxCard(
      key: const Key('admin-approvals-column'),
      title: 'Pending approvals',
      count: requests.length,
      child: requests.isEmpty
          ? const Text('No pending requests')
          : Column(
              children: [
                for (final request in requests)
                  _ApprovalRow(
                    request: request,
                    onApprove: onApprove,
                    onReject: onReject,
                  ),
              ],
            ),
    );
  }
}

class _ApprovalRow extends StatelessWidget {
  const _ApprovalRow({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  final JoinRequest request;
  final Future<void> Function(String uid) onApprove;
  final Future<void> Function(String uid) onReject;

  @override
  Widget build(BuildContext context) {
    final name =
        request.displayName.isEmpty ? 'Unnamed member' : request.displayName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFEADFD6)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${request.studentId} · ${request.department} · ${request.email}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (request.matchedDirectory) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Directory match',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              key: Key('admin-reject-${request.uid}'),
              onPressed: () => onReject(request.uid),
              child: const Text('Reject'),
            ),
            FilledButton(
              key: Key('admin-approve-${request.uid}'),
              onPressed: () => onApprove(request.uid),
              child: const Text('Approve'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedbackColumn extends StatelessWidget {
  const _FeedbackColumn({
    required this.items,
    required this.onMarkDone,
    this.onOpenFeedback,
  });

  final List<FeedbackItem> items;
  final Future<void> Function(String id) onMarkDone;
  final ValueChanged<String>? onOpenFeedback;

  @override
  Widget build(BuildContext context) {
    return _InboxCard(
      key: const Key('admin-feedback-column'),
      title: 'Open feedback',
      count: items.length,
      child: items.isEmpty
          ? const Text('No open feedback')
          : Column(
              children: [
                for (final item in items)
                  _FeedbackRow(
                    item: item,
                    onMarkDone: onMarkDone,
                    onOpenFeedback: onOpenFeedback,
                  ),
              ],
            ),
    );
  }
}

class _FeedbackRow extends StatelessWidget {
  const _FeedbackRow({
    required this.item,
    required this.onMarkDone,
    this.onOpenFeedback,
  });

  final FeedbackItem item;
  final Future<void> Function(String id) onMarkDone;
  final ValueChanged<String>? onOpenFeedback;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFEADFD6)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: InkWell(
                key: Key('admin-feedback-row-${item.id}'),
                onTap: onOpenFeedback == null
                    ? null
                    : () => onOpenFeedback!(item.id),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.text,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(item.type.label),
                      Text(
                        '${item.upvoteCount} · ${item.authorName}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
              child: TextButton(
                key: Key('admin-feedback-done-${item.id}'),
                onPressed: () => onMarkDone(item.id),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard({
    super.key,
    required this.title,
    required this.count,
    required this.child,
  });

  final String title;
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFEADFD6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
