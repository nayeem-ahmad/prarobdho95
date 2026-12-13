import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/constants/alumni_identity.dart';
import 'package:prarobdho95/models/home_content.dart';

void main() {
  test('fallback welcome uses identity copy', () {
    final page = HomePageContent.fallback();
    expect(page.forDisplay, hasLength(1));
    expect(page.forDisplay.single.type, HomeSectionType.welcome);
    expect(page.forDisplay.single.headline, AlumniIdentity.name);
    expect(page.forDisplay.single.subtitle, AlumniIdentity.affiliation);
    expect(page.forDisplay.single.body, AlumniIdentity.welcomeBody);
  });

  test('hidden and unknown types are omitted from forDisplay', () {
    final page = HomePageContent.fromMap({
      'sections': [
        {
          'id': 'welcome-1',
          'type': 'welcome',
          'visible': false,
          'headline': 'Hidden',
        },
        {
          'id': 'event-1',
          'type': 'event',
          'visible': true,
          'title': 'Reunion dinner',
          'location': 'Dhaka Club',
        },
        {
          'id': 'stats-1',
          'type': 'stats',
          'visible': true,
          'title': 'Counts',
        },
      ],
    });

    expect(page.sections, hasLength(3));
    expect(page.forDisplay, hasLength(1));
    expect(page.forDisplay.single.id, 'event-1');
    expect(page.forDisplay.single.title, 'Reunion dinner');
  });

  test('empty visible list falls back to welcome', () {
    final page = HomePageContent.fromMap({
      'sections': [
        {'id': 'news-1', 'type': 'news', 'visible': false, 'title': 'Hidden news'},
      ],
    });
    expect(page.forDisplay.single.type, HomeSectionType.welcome);
    expect(page.forDisplay.single.headline, AlumniIdentity.name);
  });

  test('round-trip preserves unknown type maps', () {
    final page = HomePageContent.fromMap({
      'sections': [
        {'id': 'x', 'type': 'stats', 'visible': true, 'title': 'Counts'},
      ],
    });
    expect(page.sections.single.wireType, 'stats');
    expect(page.sections.single.type, isNull);
    expect(page.forDisplay.single.type, HomeSectionType.welcome);
    expect(page.toMap()['sections'][0]['type'], 'stats');
    expect(page.toMap()['sections'][0]['title'], 'Counts');
  });

  test('insert, move, replace, and remove sections', () {
    var page = HomePageContent(sections: [
      HomeSection.typed(id: 'a', type: HomeSectionType.text, title: 'A'),
      HomeSection.typed(id: 'b', type: HomeSectionType.text, title: 'B'),
    ]);
    page = page.insertSection(
      1,
      HomeSection.typed(id: 'c', type: HomeSectionType.news, title: 'C'),
    );
    expect(page.sections.map((s) => s.id), ['a', 'c', 'b']);

    page = page.moveSection(2, 0);
    expect(page.sections.map((s) => s.id), ['b', 'a', 'c']);

    page = page.replaceSection(
      1,
      page.sections[1].copyWith(title: 'A edited'),
    );
    expect(page.sections[1].title, 'A edited');

    page = page.removeSectionAt(0);
    expect(page.sections.map((s) => s.id), ['a', 'c']);
  });
}
