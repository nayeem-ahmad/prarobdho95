import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/app_navigator.dart';
import 'package:prarobdho95/utils/home_classmates.dart';
import 'package:prarobdho95/widgets/home_classmates_card.dart';
import 'package:prarobdho95/widgets/home_composer_bar.dart';

Classmate _classmate(String id, String name, {String dept = 'CE'}) {
  return Classmate(
    id: id,
    data: {
      'displayName': name,
      'department': dept,
      'currentDistrict': 'Dhaka',
      'approvalStatus': 'approved',
    },
  );
}

void main() {
  testWidgets('classmates card lists members and See all', (tester) async {
    Classmate? tapped;
    var seeAll = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeClassmatesCard(
            members: [
              _classmate('u1', 'Ada'),
              _classmate('u2', 'Nayeem'),
            ],
            onSeeAll: () => seeAll = true,
            onTap: (member) => tapped = member,
          ),
        ),
      ),
    );

    expect(find.text('Classmates'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Nayeem'), findsOneWidget);
    expect(find.text('CE · Dhaka'), findsNWidgets(2));

    await tester.tap(find.text('Ada'));
    expect(tapped?.id, 'u1');

    await tester.tap(find.byKey(const Key('home-classmates-see-all')));
    expect(seeAll, isTrue);
  });

  testWidgets('classmate tap opens the member directory URL', (tester) async {
    String? path;
    AppNavigator.goPath = (value) => path = value;
    addTearDown(() => AppNavigator.goPath = null);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeClassmatesCard(
            members: [_classmate('u1', 'Ada')],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ada'));
    expect(path, '/directory/u1');
  });

  testWidgets('shows my department and All departments when a department is set',
      (tester) async {
    var showAll = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeClassmatesCard(
            members: [_classmate('u1', 'Ada', dept: 'CSE')],
            viewerDepartment: 'CSE',
            showAllDepartments: showAll,
            onShowAllChanged: (value) => showAll = value,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('home-classmates-my-dept')), findsOneWidget);
    expect(find.text('CSE'), findsWidgets);
    expect(find.byKey(const Key('home-classmates-all-depts')), findsOneWidget);
    expect(find.text('All departments'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home-classmates-all-depts')));
    expect(showAll, isTrue);
  });

  testWidgets('hides department toggle when the viewer has no department',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeClassmatesCard(
            members: [_classmate('u1', 'Ada')],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('home-classmates-my-dept')), findsNothing);
    expect(find.byKey(const Key('home-classmates-all-depts')), findsNothing);
    expect(find.text('All departments'), findsNothing);
  });

  testWidgets('composer bar shows the share hint', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeComposerBar(onTap: () => tapped = true),
        ),
      ),
    );

    expect(find.text('Share an update with the batch…'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home-composer')));
    expect(tapped, isTrue);
  });
}
