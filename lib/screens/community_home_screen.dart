import 'package:flutter/material.dart';

import '../models/home_content.dart';
import '../services/firebase_service.dart';
import '../services/home_content_service.dart';
import '../widgets/home_sections.dart';
import 'updates_screen.dart';

class CommunityHomeScreen extends StatelessWidget {
  final GlobalKey<UpdatesScreenState>? updatesKey;

  const CommunityHomeScreen({super.key, this.updatesKey});

  @override
  Widget build(BuildContext context) {
    final rawName = FirebaseService.currentUser?.displayName?.trim();
    final greetingName = (rawName != null && rawName.isNotEmpty)
        ? rawName.split(' ').first
        : 'Prarobdho 95 Member';

    return StreamBuilder<HomePageContent>(
      stream: HomeContentService.watch(),
      builder: (context, snapshot) {
        final content = snapshot.data ?? HomePageContent.fallback();
        final header = HomeSectionsView(
          sections: content.forDisplay,
          greetingName: greetingName,
          heading: HomeSectionsView.feedHeading,
        );
        return UpdatesScreen(
          key: updatesKey,
          leadingSlivers: header.slivers(context),
        );
      },
    );
  }
}
