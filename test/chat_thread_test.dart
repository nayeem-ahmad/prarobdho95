import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/chat_message.dart';
import 'package:prarobdho95/models/conversation.dart';
import 'package:prarobdho95/widgets/chat_thread.dart';

void main() {
  final batch = Conversation.fromMap('batch', {'type': 'batch'});
  final dm = Conversation.fromMap('a_b', {'type': 'dm', 'title': 'Khaled'});

  testWidgets('empty batch shows hello copy and mute', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatThread(
            conversation: batch,
            messages: const [],
            currentUid: 'u1',
            isAdmin: false,
            onSend: (_) {},
            onToggleMute: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('chat-thread')), findsOneWidget);
    expect(find.text('Say hello to the batch.'), findsOneWidget);
    expect(find.byKey(const Key('chat-mute')), findsOneWidget);
  });

  testWidgets('empty DM shows send a message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatThread(
            conversation: dm,
            messages: const [],
            currentUid: 'u1',
            isAdmin: false,
            onSend: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Send a message.'), findsOneWidget);
    expect(find.byKey(const Key('chat-mute')), findsNothing);
  });

  testWidgets('send passes trimmed text; empty shows error', (tester) async {
    String? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatThread(
            conversation: batch,
            messages: const [],
            currentUid: 'u1',
            isAdmin: false,
            onSend: (value) => sent = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(sent, isNull);
    expect(find.byKey(const Key('chat-error')), findsOneWidget);
    expect(find.text('Enter a message'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat-input')), '  hi there  ');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(sent, 'hi there');
  });

  testWidgets('batch messages show the other sender name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatThread(
            conversation: batch,
            messages: [
              ChatMessage(
                id: 'm1',
                senderId: 'u2',
                senderName: 'Khaled',
                text: 'hello batch',
                createdAt: DateTime(2026, 12, 16),
              ),
            ],
            currentUid: 'u1',
            isAdmin: false,
            onSend: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Khaled'), findsOneWidget);
    expect(find.text('hello batch'), findsOneWidget);
  });

  testWidgets('failed send keeps the draft and shows an error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatThread(
            conversation: dm,
            messages: const [],
            currentUid: 'u1',
            isAdmin: false,
            onSend: (_) => throw StateError('offline'),
          ),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('chat-input')), 'keep me');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(find.text('keep me'), findsOneWidget);
    expect(find.text('offline'), findsOneWidget);
  });
}
