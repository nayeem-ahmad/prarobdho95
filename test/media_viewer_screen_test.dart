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

Widget _host({int initialIndex = 0, List<GalleryMedia>? media}) {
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
      currentUserUid: 'viewer',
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
}
