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

  testWidgets('header count uses live media length', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: GalleryDetailScreen(
          gallery: _album(),
          isAdmin: true,
          media: [_media('m1', uid: 'u1'), _media('m2', uid: 'u2')],
          onOpenMedia: (_) {},
        ),
      ),
    );

    expect(find.text('2 Photos & Videos'), findsOneWidget);
  });

  testWidgets('member sees Select when they have an item', (tester) async {
    await tester.pumpWidget(
      _gridHost(
        isAdmin: false,
        uid: 'u1',
        media: [_media('m1', uid: 'u1'), _media('m2', uid: 'u2')],
      ),
    );

    expect(find.byKey(const Key('album-select')), findsOneWidget);
  });

  testWidgets('member without own items does not see Select', (tester) async {
    await tester.pumpWidget(
      _gridHost(
        isAdmin: false,
        uid: 'u3',
        media: [_media('m1', uid: 'u1')],
      ),
    );

    expect(find.byKey(const Key('album-select')), findsNothing);
  });

  testWidgets('select mode tap does not open the viewer', (tester) async {
    String? opened;
    await tester.pumpWidget(
      _gridHost(
        isAdmin: false,
        uid: 'u1',
        media: [_media('m1', uid: 'u1')],
        onOpenMedia: (id) => opened = id,
      ),
    );

    await tester.tap(find.byKey(const Key('album-select')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-media-m1')));
    await tester.pump();

    expect(opened, isNull);
    expect(find.byKey(const Key('album-media-check-m1')), findsOneWidget);
  });

  testWidgets('member can delete own selected item', (tester) async {
    List<String>? deleted;
    await tester.pumpWidget(
      _gridHost(
        isAdmin: false,
        uid: 'u1',
        media: [_media('m1', uid: 'u1'), _media('m2', uid: 'u2')],
        onDeleteMedia: (ids) async => deleted = ids,
      ),
    );

    await tester.tap(find.byKey(const Key('album-select')));
    await tester.pump();
    expect(find.byKey(const Key('album-media-check-m2')), findsNothing);

    await tester.tap(find.byKey(const Key('album-media-m1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-delete-selected')));
    await tester.pumpAndSettle();

    expect(find.text('Delete this item?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(deleted, ['m1']);
  });

  testWidgets('admin can select any item', (tester) async {
    List<String>? deleted;
    await tester.pumpWidget(
      _gridHost(
        isAdmin: true,
        uid: 'admin1',
        media: [_media('m1', uid: 'u1'), _media('m2', uid: 'u2')],
        onDeleteMedia: (ids) async => deleted = ids,
      ),
    );

    await tester.tap(find.byKey(const Key('album-select')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-media-m1')));
    await tester.tap(find.byKey(const Key('album-media-m2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-delete-selected')));
    await tester.pumpAndSettle();

    expect(find.text('Delete 2 items?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(deleted, ['m1', 'm2']);
  });

  testWidgets('header count drops after a member delete', (tester) async {
    await tester.pumpWidget(
      _gridHost(
        isAdmin: false,
        uid: 'u1',
        media: [_media('m1', uid: 'u1'), _media('m2', uid: 'u2')],
        onDeleteMedia: (_) async {},
      ),
    );

    expect(find.text('2 Photos & Videos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('album-select')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-media-m1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-delete-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('1 Photos & Videos'), findsOneWidget);
  });

  testWidgets('failed grid delete keeps the item', (tester) async {
    await tester.pumpWidget(
      _gridHost(
        isAdmin: false,
        uid: 'u1',
        media: [_media('m1', uid: 'u1')],
        onDeleteMedia: (_) async => throw Exception('denied'),
      ),
    );

    await tester.tap(find.byKey(const Key('album-select')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-media-m1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('album-delete-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('album-media-m1')), findsOneWidget);
    expect(find.text('1 Photos & Videos'), findsOneWidget);
    expect(find.text('Could not delete.'), findsOneWidget);
  });
}

GalleryMedia _media(String id, {required String uid}) {
  return GalleryMedia(
    id: id,
    galleryId: 'g1',
    type: MediaType.image,
    url: 'https://example.com/$id.jpg',
    uploadedByUid: uid,
    uploadedByName: 'Ada',
    uploadedAt: DateTime(2024, 1, 1),
  );
}

Widget _gridHost({
  required bool isAdmin,
  required String uid,
  required List<GalleryMedia> media,
  ValueChanged<String>? onOpenMedia,
  Future<void> Function(List<String> ids)? onDeleteMedia,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: GalleryDetailScreen(
      gallery: _album(),
      isAdmin: isAdmin,
      currentUserUid: uid,
      media: media,
      onOpenMedia: onOpenMedia ?? (_) {},
      onDeleteMedia: onDeleteMedia,
    ),
  );
}
