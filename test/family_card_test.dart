import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/family_info.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/widgets/family_card.dart';

Widget _host(
  FamilyInfo family, {
  ValueChanged<FamilyInfo>? onChanged,
  bool editing = false,
  bool showVisibility = false,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: FamilyCard(
        family: family,
        onChanged: onChanged ?? (_) {},
        editing: editing,
        showVisibility: showVisibility,
      ),
    ),
  );
}

void main() {
  testWidgets('shows Family heading', (tester) async {
    await tester.pumpWidget(_host(const FamilyInfo(uid: 'u1')));

    expect(find.byKey(const Key('family-card')), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
  });

  testWidgets('empty view shows placeholder and hides fields', (tester) async {
    await tester.pumpWidget(_host(const FamilyInfo(uid: 'u1')));

    expect(find.text('No family info recorded'), findsOneWidget);
    expect(find.byKey(const Key('family-spouse')), findsNothing);
    expect(find.text('Add child'), findsNothing);
  });

  testWidgets('view mode lists spouse and children', (tester) async {
    await tester.pumpWidget(
      _host(
        const FamilyInfo(
          uid: 'u1',
          spouseName: 'Nadia',
          childrenNames: ['Amina', 'Rahim'],
        ),
      ),
    );

    expect(find.text('No family info recorded'), findsNothing);
    expect(find.text('Nadia'), findsOneWidget);
    expect(find.text('Amina'), findsOneWidget);
    expect(find.text('Rahim'), findsOneWidget);
  });

  testWidgets('editing shows spouse field and add-child', (tester) async {
    await tester.pumpWidget(
      _host(const FamilyInfo(uid: 'u1'), editing: true),
    );

    expect(find.byKey(const Key('family-spouse')), findsOneWidget);
    expect(find.text('Spouse / partner name'), findsOneWidget);
    expect(find.byKey(const Key('family-add-child')), findsOneWidget);
    expect(find.text('Add child'), findsOneWidget);
  });

  testWidgets('add child emits a new empty name', (tester) async {
    FamilyInfo? latest;
    await tester.pumpWidget(
      _host(
        const FamilyInfo(uid: 'u1', spouseName: 'Nadia'),
        editing: true,
        onChanged: (value) => latest = value,
      ),
    );

    await tester.tap(find.byKey(const Key('family-add-child')));
    await tester.pump();

    expect(latest, isNotNull);
    expect(latest!.childrenNames, ['']);
  });

  testWidgets('visibility switches are admin-only', (tester) async {
    await tester.pumpWidget(
      _host(const FamilyInfo(uid: 'u1'), editing: true),
    );
    expect(find.byKey(const Key('family-visible-to-self')), findsNothing);
    expect(find.byKey(const Key('family-visible-to-friends')), findsNothing);

    await tester.pumpWidget(
      _host(
        const FamilyInfo(uid: 'u1'),
        editing: true,
        showVisibility: true,
      ),
    );
    expect(find.byKey(const Key('family-visible-to-self')), findsOneWidget);
    expect(find.text('Show to this member'), findsOneWidget);
    expect(find.byKey(const Key('family-visible-to-friends')), findsOneWidget);
    expect(find.text('Show to classmates'), findsOneWidget);
  });

  testWidgets('self switch emits visibleToSelf', (tester) async {
    FamilyInfo? latest;
    await tester.pumpWidget(
      _host(
        const FamilyInfo(uid: 'u1'),
        editing: true,
        showVisibility: true,
        onChanged: (value) => latest = value,
      ),
    );

    await tester.tap(find.byKey(const Key('family-visible-to-self')));
    await tester.pump();

    expect(latest?.visibleToSelf, isTrue);
    expect(latest?.visibleToFriends, isFalse);
  });
}
