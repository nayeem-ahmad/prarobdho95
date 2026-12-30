import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Unsigned Cloudinary uploads.
///
/// Preset `prarobdho95` is unsigned, so Cloudinary rejects overwrite and
/// auto-generates public IDs. Asset folder `prarobdho95` is set on the preset.
/// Each upload uses a unique public_id; Firestore stores the returned URL.
class CloudinaryService {
  static const String cloudName = 'dxmk0eosz';
  static const String uploadPreset = 'prarobdho95';
  static const String rootFolder = 'prarobdho95';

  static Uri uploadUri({String resourceType = 'image'}) => Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
      );

  static Map<String, String> unsignedFields({required String publicId}) => {
        'upload_preset': uploadPreset,
        'public_id': publicId,
      };

  static String profilePublicId(String uid, {int? timestamp}) {
    final stamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;
    return 'profiles/${uid}_$stamp';
  }

  static String fileNameBase(String fileName) {
    final normalized = fileName.toLowerCase().replaceAll(' ', '_');
    final dot = normalized.lastIndexOf('.');
    if (dot <= 0) return normalized;
    return normalized.substring(0, dot);
  }

  static String homePublicId(String fileName, {int? timestamp}) {
    final stamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;
    return 'home/${stamp}_${fileNameBase(fileName)}';
  }

  static String postPublicId(String uid, {int? timestamp, int index = 0}) {
    final stamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;
    return 'posts/${uid}_${stamp}_$index';
  }

  static String parseSecureUrl(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw 'Cloudinary upload returned an unexpected response';
    }
    final url = decoded['secure_url']?.toString().trim() ?? '';
    if (url.isEmpty) {
      throw 'Cloudinary upload returned no URL';
    }
    return url;
  }

  static Future<String> uploadBytes({
    required Uint8List bytes,
    required String publicId,
    String fileName = 'upload.jpg',
    String resourceType = 'image',
  }) async {
    final request = http.MultipartRequest('POST', uploadUri(resourceType: resourceType));
    request.fields.addAll(unsignedFields(publicId: publicId));
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final response = await request.send();
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _friendlyError(body, response.statusCode);
    }
    return parseSecureUrl(body);
  }

  static String _friendlyError(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        final message = decoded['error']['message']?.toString();
        if (message != null && message.isNotEmpty) {
          return message;
        }
      }
    } catch (_) {}
    return 'Cloudinary upload failed ($statusCode)';
  }
}
