import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/post_date_time_field.dart';

void main() {
  testWidgets('shows scheduled helper when value is in the future', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PostDateTimeField(
          value: DateTime.now().add(const Duration(days: 1)),
          onChanged: (_) {},
        ),
      ),
    ));
    expect(find.text('Post date & time'), findsOneWidget);
    expect(find.text('Scheduled — this post will appear then.'), findsOneWidget);
  });

  testWidgets('hides scheduled helper when value is now', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PostDateTimeField(
          value: DateTime.now(),
          onChanged: (_) {},
        ),
      ),
    ));
    expect(find.text('Scheduled — this post will appear then.'), findsNothing);
  });

  test('combineDateAndTime keeps calendar day and clock', () {
    final combined = PostDateTimeField.combineDateAndTime(
      DateTime(2026, 12, 20),
      const TimeOfDay(hour: 21, minute: 5),
    );
    expect(combined, DateTime(2026, 12, 20, 21, 5));
  });
}
