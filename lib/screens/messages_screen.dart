import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../services/firebase_service.dart';
import '../services/messaging_service.dart';
import '../services/role_service.dart';
import '../theme/app_theme.dart';
import '../app_navigator.dart';
import '../utils/app_paths.dart';
import '../utils/directory_columns.dart';
import '../utils/messaging_launch.dart';
import '../utils/responsive_utils.dart';
import '../widgets/chat_thread.dart';
import '../widgets/messages_inbox.dart';
import '../widgets/new_message_dialog.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    this.conversations,
    this.messages,
    this.currentUid,
    this.isAdmin = false,
    this.messagingEnabled = true,
    this.initialConversationId,
    this.onSend,
    this.splitLayout,
    this.members = const [],
    this.onConversationChanged,
  });

  final List<Conversation>? conversations;
  final List<ChatMessage>? messages;
  final String? currentUid;
  final bool isAdmin;
  final bool messagingEnabled;
  final String? initialConversationId;
  final ValueChanged<String>? onSend;
  final bool? splitLayout;
  final List<({String id, String name})> members;
  final ValueChanged<String?>? onConversationChanged;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Conversation> _conversations = [];
  List<ChatMessage> _messages = [];
  Map<String, String> _names = {};
  Conversation? _selected;
  StreamSubscription? _inboxSub;
  StreamSubscription? _threadSub;
  bool _isAdmin = false;
  bool _sending = false;
  bool _inboxReady = false;
  bool _missingConversationReported = false;

  bool get _injected => widget.conversations != null;

  String get _uid =>
      widget.currentUid ?? FirebaseService.currentUser?.uid ?? '';

  bool _split(BuildContext context) =>
      widget.splitLayout ?? ResponsiveUtils.isDesktop(context);

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.isAdmin;
    MessagingLaunch.conversationId.addListener(_selectInitial);
    if (_injected) {
      _conversations = widget.conversations!;
      _messages = widget.messages ?? const [];
      _selectInitial();
      return;
    }
    _bootLive();
    _selectInitial();
  }

  @override
  void didUpdateWidget(MessagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialConversationId == widget.initialConversationId) {
      return;
    }
    _missingConversationReported = false;
    if (widget.initialConversationId == null) {
      setState(() => _selected = null);
      return;
    }
    _selectInitial();
  }

  Future<void> _bootLive() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    await MessagingService.ensureBatch();
    final admin = await RoleService.isAdmin();
    final users = await FirebaseService.firestore.collection('users').get();
    if (!mounted) return;
    setState(() {
      _isAdmin = admin;
      _names = {
        for (final doc in users.docs)
          DirectoryColumns.callTargetId(doc.id, doc.data()):
              ((doc.data()['displayName'] as String?)?.trim().isNotEmpty == true
                  ? (doc.data()['displayName'] as String).trim()
                  : 'Member'),
      };
    });
    _inboxSub = MessagingService.watchInbox(uid).listen((items) {
      if (!mounted) return;
      Conversation? selected = _selected;
      if (selected != null) {
        selected = items.cast<Conversation?>().firstWhere(
              (c) => c?.id == selected!.id,
              orElse: () => selected,
            );
      }
      setState(() {
        _conversations = items;
        _selected = selected;
        _inboxReady = true;
      });
      if (selected != null && selected.isUnreadFor(_uid)) {
        MessagingService.markRead(selected.id, _uid);
      }
      _selectInitial();
    });
  }

  void _selectInitial() {
    final launchId = MessagingLaunch.conversationId.value;
    final id = launchId ?? widget.initialConversationId;
    if (id == null) return;
    if (_selected?.id == id) {
      if (launchId != null) MessagingLaunch.clear();
      return;
    }
    Conversation? match;
    for (final c in _conversations) {
      if (c.id == id) match = c;
    }
    if (match == null) {
      if (!_injected &&
          _inboxReady &&
          id != Conversation.batchId) {
        _reportMissingConversation();
        return;
      }
      match = id == Conversation.batchId
          ? Conversation.fromMap(Conversation.batchId, {'type': 'batch'})
          : Conversation.fromMap(id, {'type': 'dm'});
    }
    _open(match);
    if (launchId != null) MessagingLaunch.clear();
  }

  void _reportMissingConversation() {
    if (_missingConversationReported) return;
    _missingConversationReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This conversation is not available.')),
      );
      AppNavigator.replace(AppPaths.messages);
    });
  }

  void _open(Conversation conversation) {
    setState(() => _selected = conversation);
    widget.onConversationChanged?.call(conversation.id);
    if (_injected) return;
    _threadSub?.cancel();
    _threadSub = MessagingService.watchMessages(conversation.id).listen((
      items,
    ) {
      if (!mounted) return;
      setState(() => _messages = items);
    });
    MessagingService.markRead(conversation.id, _uid);
  }

  Future<void> _send(String text) async {
    if (widget.onSend != null) {
      widget.onSend!(text);
      return;
    }
    final conversation = _selected;
    final user = FirebaseService.currentUser;
    if (conversation == null || user == null) return;
    setState(() => _sending = true);
    try {
      await MessagingService.send(
        conversationId: conversation.id,
        senderId: user.uid,
        senderName: user.displayName ?? 'Member',
        senderPhotoUrl: user.photoURL,
        text: text,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleMute() async {
    final conversation = _selected;
    if (conversation == null || _injected) return;
    await MessagingService.setMuted(
      conversationId: conversation.id,
      uid: _uid,
      muted: !conversation.isMutedBy(_uid),
    );
  }

  Future<void> _delete(ChatMessage message) async {
    if (_injected || _selected == null) return;
    await FirebaseService.firestore
        .collection('conversations')
        .doc(_selected!.id)
        .collection('messages')
        .doc(message.id)
        .delete();
  }

  Future<void> _compose() async {
    var members = widget.members;
    if (!_injected && members.isEmpty) {
      final snap = await FirebaseService.firestore.collection('users').get();
      members = MessagingService.composeRecipients(
        selfUid: _uid,
        users: snap.docs
            .map((doc) => (id: doc.id, data: doc.data()))
            .toList(),
      );
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('New message'),
          content: SizedBox(
            width: 360,
            height: 420,
            child: NewMessageDialog(
              members: members,
              onPick: (id) async {
                Navigator.pop(dialogContext);
                if (_injected) {
                  _open(Conversation.fromMap(id, {'type': 'dm'}));
                  return;
                }
                try {
                  final conversationId = await MessagingService.ensureDm(
                    selfUid: _uid,
                    otherUid: id,
                  );
                  if (!mounted) return;
                  _open(
                    Conversation.fromMap(conversationId, {
                      'type': 'dm',
                      'memberIds': [_uid, id]..sort(),
                    }),
                  );
                } catch (_) {
                  if (!mounted) return;
                  _open(
                    Conversation.fromMap(Conversation.dmId(_uid, id), {
                      'type': 'dm',
                      'memberIds': [_uid, id]..sort(),
                    }),
                  );
                }
              },
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    MessagingLaunch.conversationId.removeListener(_selectInitial);
    _inboxSub?.cancel();
    _threadSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.messagingEnabled) {
      return const Center(child: Text('Messaging is turned off'));
    }
    final inbox = MessagesInbox(
      conversations: _conversations,
      currentUid: _uid,
      selectedId: _selected?.id,
      names: _names,
      onOpen: _open,
      onCompose: _compose,
    );
    final thread = _selected == null
        ? const Center(child: Text('Select a conversation'))
        : ChatThread(
            conversation: _selected!,
            messages: _messages,
            currentUid: _uid,
            isAdmin: _isAdmin,
            onSend: _send,
            onDelete: _injected ? null : _delete,
            onToggleMute: _injected ? null : _toggleMute,
            sending: _sending,
          );

    final Widget body;
    if (_split(context)) {
      body = Row(
        children: [
          SizedBox(width: 320, child: inbox),
          const VerticalDivider(width: 1),
          Expanded(child: thread),
        ],
      );
    } else if (_selected != null) {
      body = Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                _threadSub?.cancel();
                _threadSub = null;
                setState(() => _selected = null);
                widget.onConversationChanged?.call(null);
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Inbox'),
            ),
          ),
          Expanded(child: thread),
        ],
      );
    } else {
      body = inbox;
    }
    return PopScope(
      canPop: _selected == null || widget.onConversationChanged == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _selected == null) return;
        _threadSub?.cancel();
        _threadSub = null;
        setState(() => _selected = null);
        widget.onConversationChanged?.call(null);
      },
      child: Material(
        color: AppTheme.primaryLighter,
        child: body,
      ),
    );
  }
}
