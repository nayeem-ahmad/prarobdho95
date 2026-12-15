import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../services/app_settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_settings_form.dart';

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      backgroundColor: AppTheme.primaryLighter,
      body: StreamBuilder<AppSettings>(
        stream: AppSettingsService.watch(),
        builder: (context, snapshot) {
          final settings = snapshot.data ?? AppSettings.defaults;
          return AppSettingsForm(
            key: ObjectKey(settings),
            settings: settings,
            onSave: (value) async {
              await AppSettingsService.save(value);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings saved')),
              );
            },
          );
        },
      ),
    );
  }
}
