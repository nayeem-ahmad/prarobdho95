import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/new_message_dialog.dart';

void main() {
  testWidgets('filters members and picks an id', (tester) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NewMessageDialog(
            members: const [
              (id: 'u1', name: 'Ada Lovelace'),
              (id: 'u2', name: 'Khaled Hasan'),
            ],
            onPick: (id) => picked = id,
          ),
        ),
      ),
    );

    expect(find.text('Ada Lovelace'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('new-message-search')), 'khal');
    await tester.pump();
    expect(find.text('Ada Lovelace'), findsNothing);
    expect(find.text('Khaled Hasan'), findsOneWidget);

    await tester.tap(find.text('Khaled Hasan'));
    expect(picked, 'u2');
  });
}
