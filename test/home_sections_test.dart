import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/home_content.dart';
import 'package:prarobdho95/widgets/home_sections.dart';

void main() {
  testWidgets('renders greeting and visible kit sections', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSectionsView(
            greetingName: 'Nayeem',
            sections: [
              HomeSection.typed(
                id: 'w',
                type: HomeSectionType.welcome,
                headline: 'Prarobdho 95',
                subtitle: 'Alumni of BUET · Batch 95',
                body: 'Stay in touch. Show up when you can.',
              ),
              HomeSection.typed(
                id: 'e',
                type: HomeSectionType.event,
                title: 'Reunion dinner',
                date: DateTime(2026, 1, 20),
                location: 'Dhaka Club',
                body: 'Bring a classmate.',
              ),
              HomeSection.typed(
                id: 'n',
                type: HomeSectionType.news,
                title: 'The directory is live',
                date: DateTime(2026, 12, 12),
                body: 'Search by group, dept, district.',
              ),
              HomeSection.typed(
                id: 't',
                type: HomeSectionType.text,
                title: 'A note from the committee',
                body: 'Please add your current city.',
              ),
              HomeSection.typed(
                id: 'hidden',
                type: HomeSectionType.news,
                visible: false,
                title: 'Should not show',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Welcome back, Nayeem'), findsOneWidget);
    expect(find.text('Prarobdho 95'), findsOneWidget);
    expect(find.text('Alumni of BUET · Batch 95'), findsOneWidget);
    expect(find.text('Reunion dinner'), findsOneWidget);
    expect(find.text('20 Jan 2026'), findsOneWidget);
    expect(find.text('Dhaka Club'), findsOneWidget);
    expect(find.text('The directory is live'), findsOneWidget);
    expect(find.text('A note from the committee'), findsOneWidget);
    expect(find.text('Should not show'), findsNothing);
  });

  testWidgets('home sections golden', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 980));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSectionsView(
            greetingName: 'Nayeem',
            sections: [
              HomeSection.typed(
                id: 'w',
                type: HomeSectionType.welcome,
                headline: 'Prarobdho 95',
                subtitle: 'Alumni of BUET · Batch 95',
                body: 'Stay in touch. Show up when you can.',
              ),
              HomeSection.typed(
                id: 'e',
                type: HomeSectionType.event,
                title: 'Reunion dinner',
                date: DateTime(2026, 1, 20),
                time: '7:00 PM',
                location: 'Dhaka Club',
                body: 'Bring a classmate.',
              ),
              HomeSection.typed(
                id: 'n',
                type: HomeSectionType.news,
                title: 'The directory is live',
                date: DateTime(2026, 12, 12),
                body: 'Search by group, dept, district.',
              ),
              HomeSection.typed(
                id: 't',
                type: HomeSectionType.text,
                title: 'A note from the committee',
                body: 'Please add your current city so classmates can find you.',
              ),
            ],
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(HomeSectionsView),
      matchesGoldenFile('goldens/home_sections.png'),
    );
  });

  testWidgets('shows feed heading when provided', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeSectionsView(
            greetingName: 'Nayeem',
            heading: HomeSectionsView.feedHeading,
            sections: [
              HomeSection.typed(
                id: 'w',
                type: HomeSectionType.welcome,
                headline: 'Prarobdho 95',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text(HomeSectionsView.feedHeading), findsOneWidget);
    expect(find.text('Latest from the batch'), findsOneWidget);
  });
}
