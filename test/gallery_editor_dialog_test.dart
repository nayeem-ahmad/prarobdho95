import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/widgets/gallery_editor_dialog.dart';

void main() {
  testWidgets('create album form has contribution switch on by default',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: GalleryEditorDialog()),
      ),
    );

    expect(find.text('Create New Album'), findsOneWidget);
    final toggle = find.byKey(const Key('album-allow-contributions'));
    await tester.ensureVisible(toggle);
    expect(toggle, findsOneWidget);
    expect(find.text('Allow members to add photos and videos'), findsOneWidget);

    final tile = tester.widget<SwitchListTile>(toggle);
    expect(tile.value, isTrue);
  });
}
