import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/gallery_media.dart';
import 'package:prarobdho95/screens/media_viewer_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

GalleryMedia _item({
  required String id,
  String name = 'Nayeem Ahmad',
  String studentId = '9512345',
  String department = 'CSE',
  DateTime? uploadedAt,
}) {
  return GalleryMedia(
    id: id,
    galleryId: 'g1',
    type: MediaType.image,
    url: 'https://example.com/$id.jpg',
    uploadedByUid: 'u-$id',
    uploadedByName: name,
    uploadedByStudentId: studentId,
    uploadedByDepartment: department,
    uploadedAt: uploadedAt ?? DateTime(2024, 12, 19, 15, 45),
  );
}

Widget _host({
  int initialIndex = 0,
  List<GalleryMedia>? media,
  String currentUserUid = 'viewer',
  bool isAdmin = false,
  Future<void> Function(GalleryMedia media)? onDelete,
  ValueChanged<String>? onPageChanged,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaViewerScreen(
      mediaList: media ??
          [
            _item(id: 'm1'),
            _item(
              id: 'm2',
              name: 'Ayesha Rahman',
              studentId: '9501122',
              department: 'EEE',
              uploadedAt: DateTime(2024, 12, 20, 9, 5),
            ),
            _item(id: 'm3', name: 'Karim'),
          ],
      initialIndex: initialIndex,
      currentUserUid: currentUserUid,
      isAdmin: isAdmin,
      onDelete: onDelete,
      onPageChanged: onPageChanged,
    ),
  );
}

void main() {
  testWidgets('viewer shows timestamp and contributor identity', (tester) async {
    await tester.pumpWidget(_host());

    expect(find.text('Nayeem Ahmad · 9512345 · CSE'), findsWidgets);
    expect(find.text('19 Dec 2024, 3:45 PM'), findsWidgets);
  });

  testWidgets('next and prev move between items', (tester) async {
    await tester.pumpWidget(_host());

    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('album-next')));
    await tester.pumpAndSettle();

    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Ayesha Rahman · 9501122 · EEE'), findsWidgets);

    await tester.tap(find.byKey(const Key('album-prev')));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('filmstrip jump picks another item', (tester) async {
    await tester.pumpWidget(_host());

    expect(find.byKey(const Key('album-filmstrip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('album-filmstrip-m3')));
    await tester.pumpAndSettle();

    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('Karim · 9512345 · CSE'), findsWidgets);
  });

  testWidgets('arrow keys move to the next item', (tester) async {
    await tester.pumpWidget(_host());

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('owner sees delete on their item', (tester) async {
    await tester.pumpWidget(_host(currentUserUid: 'u-m1'));

    expect(find.byKey(const Key('photo-delete')), findsOneWidget);
  });

  testWidgets('other viewer does not see delete', (tester) async {
    await tester.pumpWidget(_host(currentUserUid: 'viewer'));

    expect(find.byKey(const Key('photo-delete')), findsNothing);
  });

  testWidgets('admin sees delete on another member item', (tester) async {
    await tester.pumpWidget(_host(currentUserUid: 'admin1', isAdmin: true));

    expect(find.byKey(const Key('photo-delete')), findsOneWidget);
  });

  testWidgets('delete confirm calls onDelete', (tester) async {
    GalleryMedia? deleted;
    await tester.pumpWidget(
      _host(
        currentUserUid: 'u-m1',
        onDelete: (media) async => deleted = media,
      ),
    );

    await tester.tap(find.byKey(const Key('photo-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this item?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(deleted?.id, 'm1');
  });

  testWidgets('delete reports the remaining item', (tester) async {
    String? remaining;
    await tester.pumpWidget(
      _host(
        currentUserUid: 'u-m1',
        onDelete: (_) async {},
        onPageChanged: (id) => remaining = id,
      ),
    );

    await tester.tap(find.byKey(const Key('photo-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(remaining, 'm2');
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('zoom in changes the scale label', (tester) async {
    await tester.pumpWidget(_host());

    expect(find.byKey(const Key('album-zoom-label')), findsOneWidget);
    expect(find.text('1×'), findsOneWidget);

    await tester.tap(find.byKey(const Key('album-zoom-in')));
    await tester.pump();

    expect(find.text('2×'), findsOneWidget);
    expect(find.byKey(const Key('album-filmstrip')), findsOneWidget);

    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.physics, isA<NeverScrollableScrollPhysics>());
  });

  testWidgets('deleting the last item closes the viewer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MediaViewerScreen(
                    mediaList: [_item(id: 'm1')],
                    currentUserUid: 'u-m1',
                    onDelete: (_) async {},
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('photo-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(MediaViewerScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('failed delete keeps the item', (tester) async {
    await tester.pumpWidget(
      _host(
        currentUserUid: 'u-m1',
        onDelete: (_) async => throw Exception('denied'),
      ),
    );

    await tester.tap(find.byKey(const Key('photo-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Could not delete.'), findsOneWidget);
  });
}
