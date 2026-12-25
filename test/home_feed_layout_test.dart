import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/app_settings.dart';
import 'package:prarobdho95/models/home_content.dart';
import 'package:prarobdho95/utils/home_classmates.dart';
import 'package:prarobdho95/utils/home_feed_layout.dart';
import 'package:prarobdho95/widgets/home_classmates_card.dart';
import 'package:prarobdho95/widgets/home_sections.dart';
import 'package:prarobdho95/widgets/home_two_pane.dart';

void main() {
  test('feed uses one column below 1400 and two at 1400 and above', () {
    expect(HomeFeedLayout.feedColumnsForWindow(899), 1);
    expect(HomeFeedLayout.feedColumnsForWindow(900), 1);
    expect(HomeFeedLayout.feedColumnsForWindow(1200), 1);
    expect(HomeFeedLayout.feedColumnsForWindow(1399), 1);
    expect(HomeFeedLayout.feedColumnsForWindow(1400), 2);
    expect(HomeFeedLayout.feedColumnsForWindow(1800), 2);
  });

  test('max columns 1 never yields two even at 1800', () {
    const one = AppSettings(maxFeedColumns: 1);
    expect(HomeFeedLayout.feedColumnsForWindow(1400, settings: one), 1);
    expect(HomeFeedLayout.feedColumnsForWindow(1800, settings: one), 1);
  });

  test('max columns 3 uses the third breakpoint', () {
    const three = AppSettings(maxFeedColumns: 3);
    expect(HomeFeedLayout.feedColumnsForWindow(1399, settings: three), 1);
    expect(HomeFeedLayout.feedColumnsForWindow(1400, settings: three), 2);
    expect(HomeFeedLayout.feedColumnsForWindow(1799, settings: three), 2);
    expect(HomeFeedLayout.feedColumnsForWindow(1800, settings: three), 3);
  });

  testWidgets('two-pane shell keeps a 320-wide side next to the feed',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HomeTwoPane(
            feed: ColoredBox(
              key: Key('home-desktop-feed'),
              color: Colors.red,
            ),
            side: ColoredBox(
              key: Key('home-desktop-side'),
              color: Colors.blue,
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const Key('home-desktop-side'))).width,
        HomeFeedLayout.sideColumnWidth);
    expect(
      tester.getTopLeft(find.byKey(const Key('home-desktop-feed'))).dx,
      lessThan(tester.getTopLeft(find.byKey(const Key('home-desktop-side'))).dx),
    );
  });

  testWidgets('320-wide side lays out CMS and classmates without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final header = HomeSectionsView(
      greetingName: 'Nayeem',
      sections: [
        HomeSection.typed(
          id: 'w',
          type: HomeSectionType.welcome,
          headline: 'Prarobdho 95',
          subtitle: 'Alumni of BUET · Batch 95',
          body: 'Stay in touch. Show up when you can.',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeTwoPane(
            feed: const ColoredBox(color: Colors.white),
            side: Builder(
              builder: (context) {
                return CustomScrollView(
                  slivers: [
                    ...header.slivers(context),
                    SliverToBoxAdapter(
                      child: HomeClassmatesCard(
                        members: [
                          Classmate(
                            id: 'u1',
                            data: {
                              'displayName': 'Ada',
                              'department': 'CE',
                              'currentDistrict': 'Dhaka',
                            },
                          ),
                        ],
                        viewerDepartment: 'CE',
                        showAllDepartments: false,
                        onShowAllChanged: (_) {},
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Welcome back, Nayeem'), findsOneWidget);
    expect(find.text('Classmates'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
  });
}
