import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/conversation.dart';
import 'package:prarobdho95/widgets/messages_inbox.dart';

void main() {
  final lastAt = DateTime(2026, 12, 16);

  testWidgets('inbox pins batch above a DM and marks unread', (tester) async {
    Conversation? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesInbox(
            conversations: [
              Conversation.fromMap('a_b', {
                'type': 'dm',
                'title': 'Khaled',
                'lastText': 'yo',
                'lastAt': lastAt,
              }),
              Conversation.fromMap('batch', {
                'type': 'batch',
                'lastText': 'hi',
                'lastAt': DateTime(2026, 1, 1),
              }),
            ],
            currentUid: 'u1',
            onOpen: (c) => opened = c,
            onCompose: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('messages-inbox')), findsOneWidget);
    expect(find.text('Prarobdho 95'), findsOneWidget);
    expect(find.text('Khaled'), findsOneWidget);
    expect(find.byKey(const Key('messages-unread-a_b')), findsOneWidget);
    expect(find.byKey(const Key('messages-compose')), findsOneWidget);

    final batchIndex = tester.getTopLeft(find.text('Prarobdho 95')).dy;
    final dmIndex = tester.getTopLeft(find.text('Khaled')).dy;
    expect(batchIndex, lessThan(dmIndex));

    await tester.tap(find.byKey(const Key('messages-row-a_b')));
    expect(opened?.id, 'a_b');
  });

  testWidgets('inbox titles a DM from the peer name map', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesInbox(
            conversations: [
              Conversation.fromMap('u1_u2', {
                'type': 'dm',
                'memberIds': ['u1', 'u2'],
                'lastText': 'yo',
                'lastAt': lastAt,
              }),
            ],
            currentUid: 'u1',
            names: const {'u2': 'Khaled'},
            onOpen: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Khaled'), findsOneWidget);
    expect(find.text('Member'), findsNothing);
  });

  testWidgets('empty inbox still shows the batch row', (tester) async {
    Conversation? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessagesInbox(
            conversations: const [],
            currentUid: 'u1',
            onOpen: (c) => opened = c,
          ),
        ),
      ),
    );

    expect(find.text('Prarobdho 95'), findsOneWidget);
    await tester.tap(find.byKey(const Key('messages-row-batch')));
    expect(opened?.id, 'batch');
  });
}
