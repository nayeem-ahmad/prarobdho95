import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../models/app_settings.dart';
import '../models/feedback.dart';
import '../services/app_settings_service.dart';
import '../services/feedback_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../app_navigator.dart';
import '../theme/app_theme.dart';
import '../utils/app_paths.dart';
import '../utils/feedback_markdown.dart';
import '../widgets/markdown_composer.dart';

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
    this.voteLimit,
    this.highlightedId,
    this.onHighlightChanged,
  });

  final List<FeedbackItem>? items;
  final Map<String, List<FeedbackComment>> commentsByFeedbackId;
  final String currentUserId;
  final String currentUserName;
  final bool? isAdmin;
  final bool embedded;
  final VoidCallback? onClose;
  final Future<void> Function(
    FeedbackType type,
    String text,
    String description,
  )? onShare;
  final Future<void> Function(String id)? onToggleUpvote;
  final Future<void> Function(String id)? onMarkDone;
  final Future<void> Function(String id, String text)? onAddComment;
  final Future<void> Function(String id)? onDelete;
  final int? voteLimit;
  final String? highlightedId;
  final ValueChanged<String?>? onHighlightChanged;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  bool _loadedAdmin = false;
  StreamSubscription<AppSettings>? _settingsSub;
  int _liveVoteLimit = AppSettings.defaultFeedbackVoteLimit;
  bool _missingFeedbackReported = false;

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
    if (!_injected) {
      _settingsSub = AppSettingsService.watch().listen((settings) {
        if (!mounted) return;
        setState(() {
          _liveVoteLimit =
              widget.voteLimit ?? settings.feedbackVoteLimit;
        });
      });
    }
  }

  @override
  void didUpdateWidget(FeedbackScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.highlightedId != widget.highlightedId) {
      _missingFeedbackReported = false;
    }
  }

  @override
  void dispose() {
    _settingsSub?.cancel();
    super.dispose();
  }

  Future<void> _loadAdmin() async {
    final isAdmin = await RoleService.isAdmin();
    if (mounted) {
      setState(() {
        _loadedAdmin = isAdmin;
      });
    }
  }

  Future<void> _share(
    FeedbackType type,
    String text,
    String description,
  ) async {
    if (widget.onShare != null) {
      await widget.onShare!(type, text, description);
      return;
    }
    await FeedbackService.create(
      text: text,
      description: description,
      type: type,
      authorUid: _uid,
      authorName: _name,
    );
  }

  Future<void> _toggleUpvote(
    String id,
    List<FeedbackItem> items,
    int voteLimit,
  ) async {
    if (!FeedbackItem.canAddUpvote(
      uid: _uid,
      feedbackId: id,
      items: items,
      limit: voteLimit,
    )) {
      FeedbackItem? target;
      for (final item in items) {
        if (item.id == id) {
          target = item;
          break;
        }
      }
      if (target != null && target.isOpen && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(FeedbackItem.voteLimitReachedMessage(voteLimit)),
          ),
        );
      }
      return;
    }
    if (widget.onToggleUpvote != null) {
      await widget.onToggleUpvote!(id);
      return;
    }
    await FeedbackService.toggleUpvote(
      feedbackId: id,
      uid: _uid,
      currentOpenIds: FeedbackItem.openUpvoteIds(_uid, items),
      voteLimit: voteLimit,
    );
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
      return _scaffold(
        widget.items!,
        voteLimit: widget.voteLimit ?? AppSettings.defaultFeedbackVoteLimit,
      );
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
        return _scaffold(
          snapshot.data ?? const [],
          voteLimit: widget.voteLimit ?? _liveVoteLimit,
        );
      },
    );
  }

  Widget _scaffold(List<FeedbackItem> items, {required int voteLimit}) {
    _reportMissingFeedback(items);
    final used = FeedbackItem.openUpvoteIds(_uid, items).length;
    final voteLabel = FeedbackItem.votesUsedLabel(used: used, limit: voteLimit);
    return _frame(
      voteLabel: voteLabel,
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
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = items[index];
                return _FeedbackCard(
                  item: item,
                  comments: _injected
                      ? widget.commentsByFeedbackId[item.id] ?? const []
                      : null,
                  highlighted: item.id == widget.highlightedId,
                  onHighlight: widget.onHighlightChanged == null
                      ? null
                      : () => widget.onHighlightChanged!(item.id),
                  currentUserId: _uid,
                  isAdmin: _isAdmin,
                  onToggleUpvote: () => _toggleUpvote(
                    item.id,
                    items,
                    voteLimit,
                  ),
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

  void _reportMissingFeedback(List<FeedbackItem> items) {
    final id = widget.highlightedId;
    if (id == null || _missingFeedbackReported) return;
    if (items.any((item) => item.id == id)) return;
    _missingFeedbackReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This feedback is no longer available.'),
        ),
      );
      AppNavigator.replace(AppPaths.feedback);
    });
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

  Widget _frame({required Widget body, String? voteLabel}) {
    final label = voteLabel == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                voteLabel,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          );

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
            if (label != null) label,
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
      body: label == null
          ? body
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label,
                Expanded(child: body),
              ],
            ),
    );
  }
}

class _ShareFeedbackDialog extends StatefulWidget {
  const _ShareFeedbackDialog({required this.onSubmit});

  final Future<void> Function(
    FeedbackType type,
    String text,
    String description,
  ) onSubmit;

  @override
  State<_ShareFeedbackDialog> createState() => _ShareFeedbackDialogState();
}

class _ShareFeedbackDialogState extends State<_ShareFeedbackDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  FeedbackType _type = FeedbackType.improvement;
  String? _titleError;
  String? _descriptionError;
  bool _busy = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final titleError = FeedbackItem.validateTitle(_titleController.text);
    final descriptionError = FeedbackItem.validateDescription(
      _descriptionController.text,
    );
    if (titleError != null || descriptionError != null) {
      setState(() {
        _titleError = titleError;
        _descriptionError = descriptionError;
      });
      return;
    }
    setState(() {
      _busy = true;
      _titleError = null;
      _descriptionError = null;
    });
    await widget.onSubmit(
      _type,
      _titleController.text.trim(),
      _descriptionController.text.trim(),
    );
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
        child: SingleChildScrollView(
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
                key: const Key('feedback-title-field'),
                controller: _titleController,
                maxLines: 2,
                maxLength: FeedbackItem.titleMaxLength,
                autofocus: true,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: 'Title',
                  hintText: 'What should the group consider?',
                  errorText: _titleError,
                ),
              ),
              const SizedBox(height: 8),
              MarkdownComposer(
                controller: _descriptionController,
                hint: 'Add details (optional)',
                maxLength: FeedbackItem.descriptionMaxLength,
                enabled: !_busy,
                errorText: _descriptionError,
              ),
            ],
          ),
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
    this.highlighted = false,
    this.onHighlight,
  });

  final FeedbackItem item;
  final List<FeedbackComment>? comments;
  final String currentUserId;
  final bool isAdmin;
  final Future<void> Function() onToggleUpvote;
  final Future<void> Function() onMarkDone;
  final Future<void> Function(String text) onAddComment;
  final Future<void> Function()? onDelete;
  final bool highlighted;
  final VoidCallback? onHighlight;

  @override
  State<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends State<_FeedbackCard> {
  final _commentController = TextEditingController();
  bool _busy = false;
  bool _descriptionExpanded = false;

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
      key: Key('feedback-card-${item.id}'),
      margin: EdgeInsets.zero,
      color: widget.highlighted ? AppTheme.primaryLighter : null,
      child: InkWell(
        onTap: widget.onHighlight,
        child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Upvote',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      onPressed:
                          _busy ? null : () => _run(widget.onToggleUpvote),
                      icon: Icon(
                        voted
                            ? Icons.arrow_upward
                            : Icons.arrow_upward_outlined,
                        size: 18,
                        color: voted ? AppTheme.primaryColor : null,
                      ),
                    ),
                    Text(
                      '${item.upvoteCount}',
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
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
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.type.label,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (widget.isAdmin && item.isOpen)
                            TextButton(
                              onPressed:
                                  _busy ? null : () => _run(widget.onMarkDone),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Mark done'),
                            ),
                        ],
                      ),
                      if (item.hasDescription) ...[
                        const SizedBox(height: 4),
                        if (_descriptionExpanded)
                          MarkdownBody(
                            key: Key('feedback-description-md-${item.id}'),
                            data: item.description,
                            shrinkWrap: true,
                            styleSheet: MarkdownStyleSheet(
                              p: textTheme.bodySmall,
                            ),
                          )
                        else
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _descriptionExpanded = true;
                              });
                            },
                            child: Text(
                              FeedbackMarkdown.plainText(item.description),
                              key: Key('feedback-description-${item.id}'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                if (item.isDone)
                  Container(
                    margin: const EdgeInsets.only(left: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Done',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (widget.onDelete != null)
                  PopupMenuButton<String>(
                    tooltip: 'Feedback options',
                    padding: EdgeInsets.zero,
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
            for (final comment in comments) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment.displayLine,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    Text(
                      comment.text,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
            if (widget.isAdmin) ...[
              const SizedBox(height: 6),
              TextField(
                controller: _commentController,
                minLines: 1,
                maxLines: 2,
                style: textTheme.bodySmall,
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Add an admin comment',
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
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
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Comment'),
                ),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
