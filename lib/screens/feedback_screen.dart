import 'package:flutter/material.dart';

import '../models/feedback.dart';
import '../services/feedback_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({
    super.key,
    this.items,
    this.commentsByFeedbackId = const {},
    this.currentUserId = '',
    this.currentUserName = '',
    this.isAdmin,
    this.embedded = false,
    this.onClose,
    this.onShare,
    this.onToggleUpvote,
    this.onMarkDone,
    this.onAddComment,
    this.onDelete,
  });

  final List<FeedbackItem>? items;
  final Map<String, List<FeedbackComment>> commentsByFeedbackId;
  final String currentUserId;
  final String currentUserName;
  final bool? isAdmin;
  final bool embedded;
  final VoidCallback? onClose;
  final Future<void> Function(FeedbackType type, String text)? onShare;
  final Future<void> Function(String id)? onToggleUpvote;
  final Future<void> Function(String id)? onMarkDone;
  final Future<void> Function(String id, String text)? onAddComment;
  final Future<void> Function(String id)? onDelete;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  bool _loadedAdmin = false;

  bool get _injected => widget.items != null;

  String get _uid => _injected
      ? widget.currentUserId
      : FirebaseService.currentUser?.uid ?? '';

  String get _name => _injected
      ? widget.currentUserName
      : FirebaseService.currentUser?.displayName ?? 'Member';

  bool get _isAdmin => widget.isAdmin ?? _loadedAdmin;

  @override
  void initState() {
    super.initState();
    if (!_injected && widget.isAdmin == null) {
      _loadAdmin();
    }
  }

  Future<void> _loadAdmin() async {
    final isAdmin = await RoleService.isAdmin();
    if (mounted) {
      setState(() {
        _loadedAdmin = isAdmin;
      });
    }
  }

  Future<void> _share(FeedbackType type, String text) async {
    if (widget.onShare != null) {
      await widget.onShare!(type, text);
      return;
    }
    await FeedbackService.create(
      text: text,
      type: type,
      authorUid: _uid,
      authorName: _name,
    );
  }

  Future<void> _toggleUpvote(String id) async {
    if (widget.onToggleUpvote != null) {
      await widget.onToggleUpvote!(id);
      return;
    }
    await FeedbackService.toggleUpvote(feedbackId: id, uid: _uid);
  }

  Future<void> _markDone(String id) async {
    if (widget.onMarkDone != null) {
      await widget.onMarkDone!(id);
      return;
    }
    await FeedbackService.markDone(
      feedbackId: id,
      uid: _uid,
      name: _name,
    );
  }

  Future<void> _addComment(String id, String text) async {
    if (widget.onAddComment != null) {
      await widget.onAddComment!(id, text);
      return;
    }
    await FeedbackService.addComment(
      feedbackId: id,
      authorUid: _uid,
      authorName: _name,
      text: text,
    );
  }

  Future<void> _delete(String id) async {
    if (widget.onDelete != null) {
      await widget.onDelete!(id);
      return;
    }
    await FeedbackService.delete(id);
  }

  Future<void> _openShareDialog() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ShareFeedbackDialog(onSubmit: _share),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_injected) {
      return _scaffold(widget.items!);
    }

    return StreamBuilder<List<FeedbackItem>>(
      stream: FeedbackService.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return _frame(
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _frame(
            body: Center(
              child: Text('Could not load feedback: ${snapshot.error}'),
            ),
          );
        }
        return _scaffold(snapshot.data ?? const []);
      },
    );
  }

  Widget _scaffold(List<FeedbackItem> items) {
    return _frame(
      body: items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No feedback yet. Share a bug, improvement, or idea for the group to see and upvote.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return _FeedbackCard(
                  item: item,
                  comments: _injected
                      ? widget.commentsByFeedbackId[item.id] ?? const []
                      : null,
                  currentUserId: _uid,
                  isAdmin: _isAdmin,
                  onToggleUpvote: () => _toggleUpvote(item.id),
                  onMarkDone: () => _markDone(item.id),
                  onAddComment: (text) => _addComment(item.id, text),
                  onDelete: item.canDelete(uid: _uid, isAdmin: _isAdmin)
                      ? () => _delete(item.id)
                      : null,
                );
              },
            ),
    );
  }

  Widget _shareButton({required Color color}) {
    return TextButton(
      onPressed: _openShareDialog,
      child: Text(
        'Share',
        style: TextStyle(color: color),
      ),
    );
  }

  Widget _frame({required Widget body}) {
    if (widget.embedded) {
      return ColoredBox(
        color: AppTheme.primaryLighter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: _shareButton(color: AppTheme.primaryColor),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback'),
        leading: widget.onClose == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: widget.onClose,
              ),
        actions: [
          _shareButton(color: Colors.white),
        ],
      ),
      backgroundColor: AppTheme.primaryLighter,
      body: body,
    );
  }
}

class _ShareFeedbackDialog extends StatefulWidget {
  const _ShareFeedbackDialog({required this.onSubmit});

  final Future<void> Function(FeedbackType type, String text) onSubmit;

  @override
  State<_ShareFeedbackDialog> createState() => _ShareFeedbackDialogState();
}

class _ShareFeedbackDialogState extends State<_ShareFeedbackDialog> {
  final _controller = TextEditingController();
  FeedbackType _type = FeedbackType.improvement;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final message = FeedbackItem.validateText(_controller.text);
    if (message != null) {
      setState(() {
        _error = message;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await widget.onSubmit(_type, _controller.text.trim());
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Share feedback'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Type'),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<FeedbackType>(
                  value: _type,
                  isExpanded: true,
                  items: [
                    for (final type in FeedbackType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(type.label),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              _type = value;
                            });
                          }
                        },
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 5,
              maxLength: 1000,
              autofocus: true,
              enabled: !_busy,
              decoration: InputDecoration(
                hintText: 'What should the group consider?',
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}

class _FeedbackCard extends StatefulWidget {
  const _FeedbackCard({
    required this.item,
    required this.currentUserId,
    required this.isAdmin,
    required this.onToggleUpvote,
    required this.onMarkDone,
    required this.onAddComment,
    this.comments,
    this.onDelete,
  });

  final FeedbackItem item;
  final List<FeedbackComment>? comments;
  final String currentUserId;
  final bool isAdmin;
  final Future<void> Function() onToggleUpvote;
  final Future<void> Function() onMarkDone;
  final Future<void> Function(String text) onAddComment;
  final Future<void> Function()? onDelete;

  @override
  State<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends State<_FeedbackCard> {
  final _commentController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update feedback: $e')),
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
    if (widget.comments != null) {
      return _card(widget.comments!);
    }
    return StreamBuilder<List<FeedbackComment>>(
      stream: FeedbackService.watchComments(widget.item.id),
      builder: (context, snapshot) {
        return _card(snapshot.data ?? const []);
      },
    );
  }

  Widget _card(List<FeedbackComment> comments) {
    final item = widget.item;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final voted = item.isUpvotedBy(widget.currentUserId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.text,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            item.authorName,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              item.type.label,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (item.isDone)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Done',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (widget.onDelete != null)
                  PopupMenuButton<String>(
                    tooltip: 'Feedback options',
                    onSelected: (value) {
                      if (value == 'delete') {
                        _run(widget.onDelete!);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: 'Upvote',
                  onPressed: _busy ? null : () => _run(widget.onToggleUpvote),
                  icon: Icon(
                    voted ? Icons.arrow_upward : Icons.arrow_upward_outlined,
                    color: voted ? AppTheme.primaryColor : null,
                  ),
                ),
                Text(
                  '${item.upvoteCount}',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (widget.isAdmin && item.isOpen) ...[
                  const Spacer(),
                  TextButton(
                    onPressed: _busy ? null : () => _run(widget.onMarkDone),
                    child: const Text('Mark done'),
                  ),
                ],
              ],
            ),
            for (final comment in comments) ...[
              const SizedBox(height: 8),
              Text(
                comment.displayLine,
                style: textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
              Text(comment.text),
            ],
            if (widget.isAdmin) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _commentController,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Add an admin comment',
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          final message = FeedbackItem.validateText(
                            _commentController.text,
                          );
                          if (message != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(message)),
                            );
                            return;
                          }
                          final text = _commentController.text.trim();
                          await _run(() => widget.onAddComment(text));
                          _commentController.clear();
                        },
                  child: const Text('Comment'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
