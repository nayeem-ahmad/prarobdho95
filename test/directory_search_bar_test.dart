import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/widgets/directory_search_bar.dart';

void main() {
  TextEditingController controller() {
    final c = TextEditingController();
    addTearDown(c.dispose);
    return c;
  }

  testWidgets('directory search bar shows search field and Filters control', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectorySearchBar(
            controller: controller(),
            searchQuery: '',
            hasActiveFilters: false,
            onQueryChanged: (_) {},
            onClearQuery: () {},
            onToggleFilters: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('directory-search-field')), findsOneWidget);
    expect(find.byKey(const Key('directory-filters-button')), findsOneWidget);
    expect(find.byTooltip('Filters'), findsOneWidget);
    expect(
      find.widgetWithText(TextField, 'Search by name, ID, email, or phone...'),
      findsOneWidget,
    );
  });

  testWidgets('tapping Filters calls onToggleFilters', (tester) async {
    var toggled = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectorySearchBar(
            controller: controller(),
            searchQuery: '',
            hasActiveFilters: false,
            onQueryChanged: (_) {},
            onClearQuery: () {},
            onToggleFilters: () => toggled++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('directory-filters-button')));
    expect(toggled, 1);
  });

  testWidgets('fits search and Filters on a phone-width Directory pane', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectorySearchBar(
            controller: controller(),
            searchQuery: '',
            hasActiveFilters: false,
            onQueryChanged: (_) {},
            onClearQuery: () {},
            onToggleFilters: () {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('directory-search-field')), findsOneWidget);
    expect(find.byKey(const Key('directory-filters-button')), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('directory-filters-button'))).right,
      lessThanOrEqualTo(390),
    );
  });

  testWidgets('shows a badge on Filters when filters are active', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DirectorySearchBar(
            controller: controller(),
            searchQuery: '',
            hasActiveFilters: true,
            onQueryChanged: (_) {},
            onClearQuery: () {},
            onToggleFilters: () {},
          ),
        ),
      ),
    );

    final badge = tester.widget<Badge>(
      find.descendant(
        of: find.byKey(const Key('directory-filters-button')),
        matching: find.byType(Badge),
      ),
    );
    expect(badge.isLabelVisible, isTrue);
  });
}
