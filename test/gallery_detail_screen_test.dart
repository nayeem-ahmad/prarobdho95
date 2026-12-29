import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/gallery.dart';
import 'package:prarobdho95/models/gallery_media.dart';
import 'package:prarobdho95/screens/gallery_detail_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

Gallery _album({bool allowContributions = true}) {
  return Gallery(
    id: 'g1',
    title: 'Reunion',
    description: '',
    occasionDate: DateTime(2010, 12, 19),
    createdByUid: 'admin1',
    createdByName: 'Admin',
    createdAt: DateTime(2024, 1, 1),
    isPublished: true,
    allowContributions: allowContributions,
  );
}

Widget _host(Gallery gallery, {required bool isAdmin}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: GalleryDetailScreen(
      gallery: gallery,
      isAdmin: isAdmin,
      media: const [],
    ),
  );
}

void main() {
  testWidgets('members get Add Photos on an open album', (tester) async {
    await tester.pumpWidget(_host(_album(), isAdmin: false));

    expect(find.text('Add Photos'), findsOneWidget);
  });

  testWidgets('members do not get Add Photos on a closed album', (tester) async {
    await tester.pumpWidget(
      _host(_album(allowContributions: false), isAdmin: false),
    );

    expect(find.text('Add Photos'), findsNothing);
  });

  testWidgets('admins get Add Photos on a closed album', (tester) async {
    await tester.pumpWidget(
      _host(_album(allowContributions: false), isAdmin: true),
    );

    expect(find.text('Add Photos'), findsOneWidget);
  });

  testWidgets('thumbnail tap reports the media id', (tester) async {
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GalleryDetailScreen(
          gallery: _album(),
          isAdmin: true,
          media: [
            GalleryMedia(
              id: 'm1',
              galleryId: 'g1',
              type: MediaType.image,
              url: 'https://example.com/m1.jpg',
              uploadedByUid: 'u1',
              uploadedByName: 'Ada',
              uploadedAt: DateTime(2024, 1, 1),
            ),
          ],
          onOpenMedia: (id) => opened = id,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('album-media-m1')));
    expect(opened, 'm1');
  });

  testWidgets('each item shows timestamp and contributor identity',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GalleryDetailScreen(
          gallery: _album(),
          isAdmin: true,
          media: [
            GalleryMedia(
              id: 'm1',
              galleryId: 'g1',
              type: MediaType.image,
              url: 'https://example.com/m1.jpg',
              uploadedByUid: 'u1',
              uploadedByName: 'Nayeem Ahmad',
              uploadedByStudentId: '9512345',
              uploadedByDepartment: 'CSE',
              uploadedAt: DateTime(2024, 12, 19, 15, 45),
            ),
            GalleryMedia(
              id: 'm2',
              galleryId: 'g1',
              type: MediaType.video,
              url: 'https://example.com/m2.mp4',
              thumbnailUrl: 'https://example.com/m2.jpg',
              uploadedByUid: 'u2',
              uploadedByName: 'Ayesha Rahman',
              uploadedByStudentId: '9501122',
              uploadedByDepartment: 'EEE',
              uploadedAt: DateTime(2024, 12, 20, 9, 5),
            ),
          ],
          onOpenMedia: (_) {},
        ),
      ),
    );

    expect(find.byKey(const Key('album-media-meta-m1')), findsOneWidget);
    expect(find.text('Nayeem Ahmad · 9512345 · CSE'), findsOneWidget);
    expect(find.text('19 Dec 2024, 3:45 PM'), findsOneWidget);
    expect(find.text('Ayesha Rahman · 9501122 · EEE'), findsOneWidget);
    expect(find.text('20 Dec 2024, 9:05 AM'), findsOneWidget);
  });
}
