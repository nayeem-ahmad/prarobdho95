import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/gallery.dart';
import 'package:prarobdho95/models/gallery_media.dart';

Gallery gallery({
  bool isPublished = true,
  bool? allowContributions,
}) {
  return Gallery(
    id: 'g1',
    title: 'Reunion',
    description: '',
    occasionDate: DateTime(2024, 1, 15),
    createdByUid: 'admin1',
    createdByName: 'Admin',
    createdAt: DateTime(2024, 1, 1),
    isPublished: isPublished,
    allowContributions: allowContributions ?? true,
  );
}

void main() {
  test('missing allowContributions reads as true', () {
    final item = Gallery.fromMap('g1', {
      'title': 'Reunion',
      'description': '',
      'occasionDate': DateTime(2024, 1, 15),
      'createdByUid': 'admin1',
      'createdByName': 'Admin',
      'createdAt': DateTime(2024, 1, 1),
      'isPublished': true,
    });
    expect(item.allowContributions, isTrue);
  });

  test('explicit false closes member uploads', () {
    final item = Gallery.fromMap('g1', {
      'title': 'Reunion',
      'description': '',
      'occasionDate': DateTime(2024, 1, 15),
      'createdByUid': 'admin1',
      'createdByName': 'Admin',
      'createdAt': DateTime(2024, 1, 1),
      'isPublished': true,
      'allowContributions': false,
    });
    expect(item.allowContributions, isFalse);
    expect(item.toFirestore()['allowContributions'], isFalse);
  });

  test('canUpload is published and (admin or contributions on)', () {
    expect(gallery().canUpload(isAdmin: false), isTrue);
    expect(
      gallery(allowContributions: false).canUpload(isAdmin: false),
      isFalse,
    );
    expect(
      gallery(allowContributions: false).canUpload(isAdmin: true),
      isTrue,
    );
    expect(
      gallery(isPublished: false).canUpload(isAdmin: true),
      isFalse,
    );
    expect(
      gallery(isPublished: false, allowContributions: true)
          .canUpload(isAdmin: false),
      isFalse,
    );
  });

  test('overallComment round-trips on media', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'caption': 'The old cafeteria',
      'overallComment': 'Reunion 2010 from my camera',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 1, 15),
    });
    expect(media.caption, 'The old cafeteria');
    expect(media.overallComment, 'Reunion 2010 from my camera');
    expect(media.toFirestore()['overallComment'], 'Reunion 2010 from my camera');
    expect(media.toFirestore()['caption'], 'The old cafeteria');
  });

  test('missing overallComment reads as empty', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'video',
      'url': 'https://example.com/a.mp4',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 1, 15),
    });
    expect(media.overallComment, '');
    expect(media.caption, '');
    expect(media.type, MediaType.video);
  });
}
