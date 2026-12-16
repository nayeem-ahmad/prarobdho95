import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../theme/app_theme.dart';

class ChatThread extends StatefulWidget {
  const ChatThread({
    super.key,
    required this.conversation,
    required this.messages,
    required this.currentUid,
    required this.isAdmin,
    required this.onSend,
    this.onDelete,
    this.onToggleMute,
    this.sending = false,
  });

  final Conversation conversation;
  final List<ChatMessage> messages;
  final String currentUid;
  final bool isAdmin;
  final FutureOr<void> Function(String) onSend;
  final void Function(ChatMessage)? onDelete;
  final VoidCallback? onToggleMute;
  final bool sending;

  @override
  State<ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<ChatThread> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final error = ChatMessage.validateText(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final text = _controller.text.trim();
    setState(() => _error = null);
    try {
      await widget.onSend(text);
      if (!mounted) return;
      _controller.clear();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is StateError ? e.message : 'Could not send';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBatch = widget.conversation.type == ConversationType.batch;
    return Column(
      key: const Key('chat-thread'),
      children: [
        if (widget.onToggleMute != null && isBatch)
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              key: const Key('chat-mute'),
              tooltip: widget.conversation.isMutedBy(widget.currentUid)
                  ? 'Unmute'
                  : 'Mute',
              onPressed: widget.onToggleMute,
              icon: Icon(
                widget.conversation.isMutedBy(widget.currentUid)
                    ? Icons.notifications_off
                    : Icons.notifications_none,
              ),
            ),
          ),
        Expanded(
          child: widget.messages.isEmpty
              ? Center(
                  child: Text(
                    isBatch ? 'Say hello to the batch.' : 'Send a message.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                )
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: widget.messages.length,
                  itemBuilder: (context, index) {
                    final message = widget.messages[
                        widget.messages.length - 1 - index];
                    final mine = message.senderId == widget.currentUid;
                    final canDelete = message.canDelete(
                      uid: widget.currentUid,
                      isAdmin: widget.isAdmin,
                      type: widget.conversation.type,
                    );
                    final showSender = isBatch && !mine;
                    final bubble = Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: mine ? AppTheme.primaryColor : AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        message.text,
                        style: TextStyle(
                          color: mine ? Colors.white : Colors.black87,
                        ),
                      ),
                    );
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: mine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            if (showSender)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 4,
                                  right: 4,
                                  bottom: 4,
                                ),
                                child: Text(
                                  message.senderName.trim().isEmpty
                                      ? 'Member'
                                      : message.senderName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            canDelete && widget.onDelete != null
                                ? PopupMenuButton<String>(
                                    onSelected: (_) =>
                                        widget.onDelete!(message),
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                    ],
                                    child: bubble,
                                  )
                                : bubble,
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _error!,
              key: const Key('chat-error'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('chat-input'),
                  controller: _controller,
                  enabled: !widget.sending,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Message',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              IconButton(
                key: const Key('chat-send'),
                tooltip: 'Send',
                onPressed: widget.sending ? null : _submit,
                icon: const Icon(Icons.send),
                color: AppTheme.primaryColor,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
