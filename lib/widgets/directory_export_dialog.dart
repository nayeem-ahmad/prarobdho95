import 'package:flutter/material.dart';

import '../utils/directory_export.dart';

Future<DirectoryExportFormat?> showDirectoryExportDialog(
  BuildContext context,
) {
  return showDialog<DirectoryExportFormat>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Download directory'),
        content: const Text('CSV opens in Excel, Sheets, and Numbers.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('export-directory-csv'),
            onPressed: () =>
                Navigator.pop(context, DirectoryExportFormat.csv),
            child: const Text('CSV'),
          ),
          TextButton(
            key: const Key('export-directory-excel'),
            onPressed: () =>
                Navigator.pop(context, DirectoryExportFormat.excel),
            child: const Text('Excel'),
          ),
        ],
      );
    },
  );
}
