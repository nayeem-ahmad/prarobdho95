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

  test('contributor student id and department round-trip', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem Ahmad',
      'uploadedByStudentId': '9512345',
      'uploadedByDepartment': 'CSE',
      'uploadedAt': DateTime(2024, 12, 19, 15, 45),
    });
    expect(media.uploadedByStudentId, '9512345');
    expect(media.uploadedByDepartment, 'CSE');
    expect(media.toFirestore()['uploadedByStudentId'], '9512345');
    expect(media.toFirestore()['uploadedByDepartment'], 'CSE');
  });

  test('missing contributor identity reads as empty', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 1, 15),
    });
    expect(media.uploadedByStudentId, '');
    expect(media.uploadedByDepartment, '');
  });

  test('contributorLabel is name, student id, and department', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem Ahmad',
      'uploadedByStudentId': '9512345',
      'uploadedByDepartment': 'CSE',
      'uploadedAt': DateTime(2024, 12, 19, 15, 45),
    });
    expect(media.contributorLabel, 'Nayeem Ahmad · 9512345 · CSE');
  });

  test('contributorLabel skips blank identity fields', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19, 15, 45),
    });
    expect(media.contributorLabel, 'Nayeem');
  });

  test('uploadedAtLabel is a date and time stamp', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19, 15, 45),
    });
    expect(media.uploadedAtLabel, '19 Dec 2024, 3:45 PM');
  });

  test('withContributorProfile fills missing student id and department', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19, 15, 45),
    });
    final filled = media.withContributorProfile({
      'displayName': 'Nayeem Ahmad',
      'studentId': '9512345',
      'department': 'CSE',
    });
    expect(filled.uploadedByStudentId, '9512345');
    expect(filled.uploadedByDepartment, 'CSE');
    expect(filled.uploadedByName, 'Nayeem');
  });

  test('withContributorProfile uses graduationSubject when department is empty',
      () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19),
    });
    final filled = media.withContributorProfile({
      'studentId': '9512345',
      'graduationSubject': 'EEE',
    });
    expect(filled.uploadedByDepartment, 'EEE');
  });

  test('canDelete is true for the uploader', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19),
    });
    expect(media.canDelete(uid: 'u1', isAdmin: false), isTrue);
  });

  test('canDelete is false for another member', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19),
    });
    expect(media.canDelete(uid: 'u2', isAdmin: false), isFalse);
  });

  test('canDelete is false when uid is empty', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19),
    });
    expect(media.canDelete(uid: '', isAdmin: false), isFalse);
  });

  test('canDelete is true for admin on any item', () {
    final media = GalleryMedia.fromMap('m1', {
      'galleryId': 'g1',
      'type': 'image',
      'url': 'https://example.com/a.jpg',
      'uploadedByUid': 'u1',
      'uploadedByName': 'Nayeem',
      'uploadedAt': DateTime(2024, 12, 19),
    });
    expect(media.canDelete(uid: 'admin1', isAdmin: true), isTrue);
  });
}
