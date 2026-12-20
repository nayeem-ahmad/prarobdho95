import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/gallery.dart';
import 'package:prarobdho95/screens/albums_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

Gallery _album({
  String id = 'g1',
  String title = 'Reunion 2010',
  bool allowContributions = true,
}) {
  return Gallery(
    id: id,
    title: title,
    description: '',
    occasionDate: DateTime(2010, 12, 19),
    createdByUid: 'admin1',
    createdByName: 'Admin',
    createdAt: DateTime(2024, 1, 1),
    isPublished: true,
    allowContributions: allowContributions,
  );
}

Widget _host({
  List<Gallery>? galleries,
  bool embedded = true,
  ValueChanged<String>? onOpenGallery,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: AlbumsScreen(
      embedded: embedded,
      galleries: galleries ?? const [],
      onOpenGallery: onOpenGallery,
    ),
  );
}

void main() {
  testWidgets('empty albums list shows No albums yet', (tester) async {
    await tester.pumpWidget(_host());

    expect(find.text('No albums yet'), findsOneWidget);
    expect(find.text('No Memories Yet'), findsNothing);
  });

  testWidgets('lists published album titles', (tester) async {
    await tester.pumpWidget(
      _host(galleries: [_album(), _album(id: 'g2', title: 'Convocation')]),
    );

    expect(find.text('Reunion 2010'), findsOneWidget);
    expect(find.text('Convocation'), findsOneWidget);
  });

  testWidgets('mobile overlay shows Albums app bar', (tester) async {
    await tester.pumpWidget(_host(embedded: false));

    expect(find.widgetWithText(AppBar, 'Albums'), findsOneWidget);
  });

  testWidgets('album card tap reports the gallery id', (tester) async {
    String? opened;
    await tester.pumpWidget(
      _host(
        galleries: [_album()],
        onOpenGallery: (id) => opened = id,
      ),
    );

    await tester.tap(find.text('Reunion 2010'));
    expect(opened, 'g1');
  });
}
