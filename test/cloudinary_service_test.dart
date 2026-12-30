import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/services/cloudinary_service.dart';

void main() {
  test('unsigned uploads go to dxmk0eosz under folder prarobdho95', () {
    expect(CloudinaryService.cloudName, 'dxmk0eosz');
    expect(CloudinaryService.uploadPreset, 'prarobdho95');
    expect(
      CloudinaryService.uploadUri(),
      Uri.parse('https://api.cloudinary.com/v1_1/dxmk0eosz/image/upload'),
    );
    expect(
      CloudinaryService.uploadUri(resourceType: 'auto'),
      Uri.parse('https://api.cloudinary.com/v1_1/dxmk0eosz/auto/upload'),
    );

    final fields = CloudinaryService.unsignedFields(publicId: 'profiles/abc');
    expect(fields['upload_preset'], 'prarobdho95');
    expect(fields.containsKey('folder'), isFalse);
    expect(fields.containsKey('overwrite'), isFalse);
    expect(fields['public_id'], 'profiles/abc');
  });

  test('parses secure_url from a Cloudinary upload response', () {
    expect(
      CloudinaryService.parseSecureUrl(
        '{"secure_url":"https://res.cloudinary.com/dxmk0eosz/image/upload/v1/prarobdho95/profiles/abc.jpg"}',
      ),
      'https://res.cloudinary.com/dxmk0eosz/image/upload/v1/prarobdho95/profiles/abc.jpg',
    );
  });

  test('profile public ids stay unique without overwrite', () {
    expect(
      CloudinaryService.profilePublicId('user-1', timestamp: 1700000000000),
      'profiles/user-1_1700000000000',
    );
  });

  test('home public ids use timestamp and file base', () {
    expect(
      CloudinaryService.homePublicId('reunion.jpg', timestamp: 1),
      'home/1_reunion',
    );
  });

  test('post public ids include uid timestamp and index', () {
    expect(
      CloudinaryService.postPublicId('u1', timestamp: 9, index: 2),
      'posts/u1_9_2',
    );
  });
}
