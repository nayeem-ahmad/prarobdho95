import 'package:flutter/material.dart';

import '../models/suggestion.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../services/suggestion_service.dart';
import '../theme/app_theme.dart';

class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({
    super.key,
    this.suggestions,
    this.commentsBySuggestionId = const {},
    this.currentUserId = '',
    this.currentUserName = '',
    this.isAdmin,
    this.onShare,
    this.onToggleUpvote,
    this.onMarkDone,
    this.onAddComment,
    this.onDelete,
  });

  final List<Suggestion>? suggestions;
  final Map<String, List<SuggestionComment>> commentsBySuggestionId;
  final String currentUserId;
  final String currentUserName;
  final bool? isAdmin;
  final Future<void> Function(String text)? onShare;
  final Future<void> Function(String id)? onToggleUpvote;
  final Future<void> Function(String id)? onMarkDone;
  final Future<void> Function(String id, String text)? onAddComment;
  final Future<void> Function(String id)? onDelete;

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  bool _loadedAdmin = false;

  bool get _injected => widget.suggestions != null;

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

  Future<void> _share(String text) async {
    if (widget.onShare != null) {
      await widget.onShare!(text);
      return;
    }
    await SuggestionService.create(
      text: text,
      authorUid: _uid,
      authorName: _name,
    );
  }

  Future<void> _toggleUpvote(String id) async {
    if (widget.onToggleUpvote != null) {
      await widget.onToggleUpvote!(id);
      return;
    }
    await SuggestionService.toggleUpvote(suggestionId: id, uid: _uid);
  }

  Future<void> _markDone(String id) async {
    if (widget.onMarkDone != null) {
      await widget.onMarkDone!(id);
      return;
    }
    await SuggestionService.markDone(
      suggestionId: id,
      uid: _uid,
      name: _name,
    );
  }

  Future<void> _addComment(String id, String text) async {
    if (widget.onAddComment != null) {
      await widget.onAddComment!(id, text);
      return;
    }
    await SuggestionService.addComment(
      suggestionId: id,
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
    await SuggestionService.delete(id);
  }

  Future<void> _openShareDialog() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _ShareSuggestionDialog(onSubmit: _share),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_injected) {
      return _scaffold(widget.suggestions!);
    }

    return StreamBuilder<List<Suggestion>>(
      stream: SuggestionService.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Suggestions')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Suggestions')),
            body: Center(
              child: Text('Could not load suggestions: ${snapshot.error}'),
            ),
          );
        }
        return _scaffold(snapshot.data ?? const []);
      },
    );
  }

  Widget _scaffold(List<Suggestion> suggestions) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suggestions'),
        actions: [
          TextButton(
            onPressed: _openShareDialog,
            child: const Text(
              'Share',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      backgroundColor: AppTheme.primaryLighter,
      body: suggestions.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No suggestions yet. Share one for the group to see and upvote.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = suggestions[index];
                return _SuggestionCard(
                  suggestion: item,
                  comments: _injected
                      ? widget.commentsBySuggestionId[item.id] ?? const []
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
}

class _ShareSuggestionDialog extends StatefulWidget {
  const _ShareSuggestionDialog({required this.onSubmit});

  final Future<void> Function(String text) onSubmit;

  @override
  State<_ShareSuggestionDialog> createState() => _ShareSuggestionDialogState();
}

class _ShareSuggestionDialogState extends State<_ShareSuggestionDialog> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final message = Suggestion.validateText(_controller.text);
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
    await widget.onSubmit(_controller.text.trim());
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Share a suggestion'),
      content: TextField(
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

class _SuggestionCard extends StatefulWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.currentUserId,
    required this.isAdmin,
    required this.onToggleUpvote,
    required this.onMarkDone,
    required this.onAddComment,
    this.comments,
    this.onDelete,
  });

  final Suggestion suggestion;
  final List<SuggestionComment>? comments;
  final String currentUserId;
  final bool isAdmin;
  final Future<void> Function() onToggleUpvote;
  final Future<void> Function() onMarkDone;
  final Future<void> Function(String text) onAddComment;
  final Future<void> Function()? onDelete;

  @override
  State<_SuggestionCard> createState() => _SuggestionCardState();
}

class _SuggestionCardState extends State<_SuggestionCard> {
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
          SnackBar(content: Text('Could not update suggestion: $e')),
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
    return StreamBuilder<List<SuggestionComment>>(
      stream: SuggestionService.watchComments(widget.suggestion.id),
      builder: (context, snapshot) {
        return _card(snapshot.data ?? const []);
      },
    );
  }

  Widget _card(List<SuggestionComment> comments) {
    final item = widget.suggestion;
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
                      Text(
                        item.authorName,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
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
                    tooltip: 'Suggestion options',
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
                          final message = Suggestion.validateText(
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
