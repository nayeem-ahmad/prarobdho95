import 'package:flutter/material.dart';

import '../models/conversation.dart';
import '../theme/app_theme.dart';

class MessagesInbox extends StatelessWidget {
  const MessagesInbox({
    super.key,
    required this.conversations,
    required this.currentUid,
    required this.onOpen,
    this.selectedId,
    this.onCompose,
    this.names = const {},
  });

  final List<Conversation> conversations;
  final String currentUid;
  final String? selectedId;
  final ValueChanged<Conversation> onOpen;
  final VoidCallback? onCompose;
  final Map<String, String> names;

  static final _syntheticBatch = Conversation.fromMap(
    Conversation.batchId,
    {'type': 'batch'},
  );

  @override
  Widget build(BuildContext context) {
    final rows = conversations.isEmpty
        ? [_syntheticBatch]
        : Conversation.pinBatchFirst(conversations);
    return Column(
      key: const Key('messages-inbox'),
      children: [
        if (onCompose != null)
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              key: const Key('messages-compose'),
              tooltip: 'New message',
              onPressed: onCompose,
              icon: const Icon(Icons.edit_square),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final conversation = rows[index];
              final peer = conversation.peerId(currentUid);
              final title = conversation.inboxTitle(
                currentUid,
                peerName: peer == null ? null : names[peer],
              );
              final unread = conversation.isUnreadFor(currentUid);
              return ListTile(
                key: Key('messages-row-${conversation.id}'),
                selected: selectedId == conversation.id,
                selectedTileColor: AppTheme.primaryLight,
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryLight,
                  child: Icon(
                    conversation.type == ConversationType.batch
                        ? Icons.groups
                        : Icons.person,
                    color: AppTheme.primaryColor,
                  ),
                ),
                title: Text(
                  title,
                  style: TextStyle(
                    fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                subtitle: conversation.lastText.isEmpty
                    ? null
                    : Text(
                        conversation.lastText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: unread
                    ? Container(
                        key: Key('messages-unread-${conversation.id}'),
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryColor,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
                onTap: () => onOpen(conversation),
              );
            },
          ),
        ),
      ],
    );
  }
}
