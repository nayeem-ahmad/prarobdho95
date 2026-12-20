import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

class DirectoryFileSaver {
  static Future<void> save({
    required String filename,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (kIsWeb) {
      await FilePicker.platform.saveFile(
        fileName: filename,
        bytes: bytes,
      );
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, mimeType: mimeType, name: filename),
        ],
        fileNameOverrides: [filename],
      ),
    );
  }
}
