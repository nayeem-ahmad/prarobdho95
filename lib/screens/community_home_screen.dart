import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/home_content.dart';
import '../services/app_settings_service.dart';
import '../services/firebase_service.dart';
import '../services/home_content_service.dart';
import '../theme/app_theme.dart';
import '../utils/home_classmates.dart';
import '../utils/responsive_utils.dart';
import '../widgets/home_classmates_card.dart';
import '../widgets/home_composer_bar.dart';
import '../widgets/home_sections.dart';
import '../widgets/home_two_pane.dart';
import 'updates_screen.dart';
import 'user_detail_screen.dart';

class CommunityHomeScreen extends StatelessWidget {
  final GlobalKey<UpdatesScreenState>? updatesKey;
  final bool canPost;
  final VoidCallback? onCreatePost;
  final VoidCallback? onSeeAllDirectory;

  const CommunityHomeScreen({
    super.key,
    this.updatesKey,
    this.canPost = false,
    this.onCreatePost,
    this.onSeeAllDirectory,
  });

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
        final isDesktop = ResponsiveUtils.isDesktop(context);
        final header = HomeSectionsView(
          sections: content.forDisplay,
          greetingName: greetingName,
          heading: isDesktop ? null : HomeSectionsView.feedHeading,
        );

        if (isDesktop) {
          return StreamBuilder<AppSettings>(
            stream: AppSettingsService.watch(),
            builder: (context, settingsSnap) {
              final settings = settingsSnap.data ?? AppSettings.defaults;
              return HomeTwoPane(
                sideWidth: settings.sideColumnWidth,
                feed: UpdatesScreen(
                  key: updatesKey,
                  leadingSlivers: [
                    if (canPost && onCreatePost != null)
                      SliverToBoxAdapter(
                        child: HomeComposerBar(onTap: onCreatePost!),
                      ),
                  ],
                ),
                side: ColoredBox(
                  color: AppTheme.primaryLighter,
                  child: CustomScrollView(
                    slivers: [
                      ...header.slivers(context),
                      SliverToBoxAdapter(
                        child: _HomeClassmatesSide(
                          onSeeAll: onSeeAllDirectory,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }

        return UpdatesScreen(
          key: updatesKey,
          leadingSlivers: header.slivers(context),
        );
      },
    );
  }
}

class _HomeClassmatesSide extends StatelessWidget {
  final VoidCallback? onSeeAll;

  const _HomeClassmatesSide({this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseService.firestore.collection('users').snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const [];
        final members = pickClassmates(
          docs.map((doc) {
            final data = doc.data();
            final map =
                data is Map<String, dynamic> ? data : <String, dynamic>{};
            return MapEntry(doc.id, map);
          }),
        );
        return HomeClassmatesCard(
          members: members,
          onSeeAll: onSeeAll,
          onTap: (member) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => UserDetailScreen(
                  userId: member.id,
                  userData: member.data,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
