import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/gallery.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/widgets/media_upload_dialog.dart';

Gallery _album() {
  return Gallery(
    id: 'g1',
    title: 'Reunion',
    description: '',
    occasionDate: DateTime(2024, 1, 15),
    createdByUid: 'admin1',
    createdByName: 'Admin',
    createdAt: DateTime(2024, 1, 1),
    isPublished: true,
  );
}

PlatformFile _file(String name) {
  return PlatformFile(
    name: name,
    size: 12,
    bytes: Uint8List.fromList(List<int>.filled(12, 1)),
  );
}

void main() {
  testWidgets('upload form has overall comment and a comment per file',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MediaUploadDialog(
            gallery: _album(),
            initialFiles: [_file('a.jpg'), _file('b.mp4')],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('album-upload-overall')), findsOneWidget);
    expect(find.text('Overall comment'), findsOneWidget);
    expect(find.byKey(const Key('album-upload-file-comment-0')), findsOneWidget);
    expect(find.byKey(const Key('album-upload-file-comment-1')), findsOneWidget);
    expect(find.text('Comment'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('album-upload-overall')),
      'Reunion 2010 from my camera',
    );
    await tester.enterText(
      find.byKey(const Key('album-upload-file-comment-0')),
      'The old cafeteria',
    );
    expect(find.text('Reunion 2010 from my camera'), findsOneWidget);
    expect(find.text('The old cafeteria'), findsOneWidget);
  });
}
