import 'package:flutter/material.dart';

import '../models/home_content.dart';
import '../services/firebase_service.dart';
import '../services/home_content_service.dart';
import '../theme/app_theme.dart';
import '../widgets/home_sections.dart';

class CommunityHomeScreen extends StatelessWidget {
  const CommunityHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rawName = FirebaseService.currentUser?.displayName?.trim();
    final greetingName = (rawName != null && rawName.isNotEmpty)
        ? rawName.split(' ').first
        : 'Prarobdho 95 Member';

    return StreamBuilder<HomePageContent>(
      stream: HomeContentService.watch(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const ColoredBox(
            color: AppTheme.primaryLighter,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final content = snapshot.data ?? HomePageContent.fallback();
        return HomeSectionsView(
          sections: content.forDisplay,
          greetingName: greetingName,
        );
      },
    );
  }
}
