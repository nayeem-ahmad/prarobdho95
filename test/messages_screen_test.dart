import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/conversation.dart';
import 'package:prarobdho95/screens/messages_screen.dart';

void main() {
  final conversations = [
    Conversation.fromMap('batch', {
      'type': 'batch',
      'lastText': 'hi',
      'lastAt': DateTime(2026, 1, 1),
    }),
    Conversation.fromMap('a_b', {
      'type': 'dm',
      'title': 'Khaled',
      'lastText': 'yo',
      'lastAt': DateTime(2026, 12, 16),
    }),
  ];

  testWidgets('shows batch and DM in the inbox', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MessagesScreen(
          conversations: conversations,
          messages: const [],
          currentUid: 'u1',
          splitLayout: true,
        ),
      ),
    );

    expect(find.text('Prarobdho 95'), findsWidgets);
    expect(find.text('Khaled'), findsOneWidget);
  });

  testWidgets('tapping a DM on split layout shows the thread', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MessagesScreen(
          conversations: conversations,
          messages: const [],
          currentUid: 'u1',
          splitLayout: true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('messages-row-a_b')));
    await tester.pump();
    expect(find.byKey(const Key('chat-thread')), findsOneWidget);
    expect(find.text('Send a message.'), findsOneWidget);
  });

  testWidgets('tapping a conversation reports its id', (tester) async {
    String? reported;
    await tester.pumpWidget(
      MaterialApp(
        home: MessagesScreen(
          conversations: conversations,
          messages: const [],
          currentUid: 'u1',
          splitLayout: true,
          onConversationChanged: (id) => reported = id,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('messages-row-a_b')));
    await tester.pump();
    expect(reported, 'a_b');
  });

  testWidgets('system back from a thread reports null', (tester) async {
    String? reported;
    await tester.pumpWidget(
      MaterialApp(
        home: MessagesScreen(
          conversations: conversations,
          messages: const [],
          currentUid: 'u1',
          splitLayout: false,
          onConversationChanged: (id) => reported = id,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('messages-row-a_b')));
    await tester.pump();
    expect(reported, 'a_b');
    expect(find.byKey(const Key('chat-thread')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(reported, isNull);
    expect(find.byKey(const Key('messages-row-a_b')), findsOneWidget);
  });

  testWidgets('picking a member from New message opens the composer',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MessagesScreen(
          conversations: conversations,
          messages: const [],
          currentUid: 'u1',
          splitLayout: false,
          members: const [
            (id: 'u2', name: 'Khaled Hasan'),
          ],
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('messages-compose')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khaled Hasan'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-thread')), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsOneWidget);
    expect(find.text('New message'), findsNothing);
  });

  testWidgets('messaging off shows turned-off copy', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MessagesScreen(
          conversations: [],
          messages: [],
          currentUid: 'u1',
          messagingEnabled: false,
        ),
      ),
    );

    expect(find.text('Messaging is turned off'), findsOneWidget);
    expect(find.byKey(const Key('messages-inbox')), findsNothing);
  });
}
