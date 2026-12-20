import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/presence_badge.dart';

void main() {
  testWidgets('shows Available tooltip and presence-dot when online',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PresenceBadge(
            online: true,
            child: CircleAvatar(radius: 14),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('presence-dot')), findsOneWidget);
    expect(find.byTooltip('Available'), findsOneWidget);
  });

  testWidgets('hides presence-dot when offline', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PresenceBadge(
            online: false,
            child: CircleAvatar(radius: 14),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('presence-dot')), findsNothing);
    expect(find.byTooltip('Available'), findsNothing);
  });
}
