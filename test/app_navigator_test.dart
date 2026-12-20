import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/app_navigator.dart';

void main() {
  tearDown(() {
    AppNavigator.goPath = null;
    AppNavigator.replacePath = null;
  });

  testWidgets('path-driven compose success replaces home', (tester) async {
    String? replaced;
    AppNavigator.goPath = (_) {};
    AppNavigator.replacePath = (p) => replaced = p;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => AppNavigator.finishCompose(context),
              child: const Text('done'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('done'));
    expect(replaced, '/');
    expect(find.text('done'), findsOneWidget);
  });

  testWidgets('non-path compose success pops true', (tester) async {
    Object? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                result = await Navigator.push<Object?>(
                  context,
                  MaterialPageRoute<Object?>(
                    builder: (ctx) => Scaffold(
                      body: TextButton(
                        onPressed: () => AppNavigator.finishCompose(ctx),
                        child: const Text('done'),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('open'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('done'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}
