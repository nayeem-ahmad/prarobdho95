import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post.dart';
import 'package:prarobdho95/theme/app_theme.dart';
import 'package:prarobdho95/widgets/activity_card.dart';

Post _activity({
  String type = 'joined',
  String text = 'Welcome Nayeem (EEE) to Prarobdho 95!',
  List<TaggedMember> tagged = const [],
}) {
  return Post(
    id: 'activity_1',
    authorUid: 'system',
    authorName: 'Prarobdho 95',
    text: text,
    createdAt: DateTime(2026, 12, 19, 10),
    postType: 'member_activity',
    activityType: type,
    linkedMemberUid: 'u1',
    taggedMembers: tagged,
  );
}

Widget _host(
  Post post, {
  bool isAdmin = false,
  VoidCallback? onHide,
  VoidCallback? onDelete,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: ActivityCard(
        post: post,
        currentUserUid: 'member',
        isAdmin: isAdmin,
        onLike: () {},
        onComment: () {},
        onHide: onHide,
        onDelete: onDelete,
      ),
    ),
  );
}

void main() {
  testWidgets('joined card shows welcome text and Say hi', (tester) async {
    await tester.pumpWidget(_host(_activity()));

    expect(find.byKey(const Key('activity-card')), findsOneWidget);
    expect(find.text('Welcome Nayeem (EEE) to Prarobdho 95!'), findsOneWidget);
    expect(find.byKey(const Key('activity-say-hi')), findsOneWidget);
    expect(find.text('Say hi'), findsOneWidget);
    expect(find.byKey(const Key('activity-comment')), findsOneWidget);

    final card = tester.widget<Card>(find.byType(Card));
    expect(card.color, Colors.white);
    expect(card.elevation, 2);
  });

  testWidgets('photo card likes without Say hi', (tester) async {
    await tester.pumpWidget(
      _host(
        _activity(
          type: 'photo',
          text: 'Nayeem added a profile photo.',
        ),
      ),
    );

    expect(find.text('Nayeem added a profile photo.'), findsOneWidget);
    expect(find.byKey(const Key('activity-say-hi')), findsNothing);
    expect(find.byKey(const Key('activity-like')), findsOneWidget);
  });

  testWidgets('admin overflow includes Hide and Delete', (tester) async {
    var hidden = false;
    var deleted = false;
    await tester.pumpWidget(
      _host(
        _activity(),
        isAdmin: true,
        onHide: () => hidden = true,
        onDelete: () => deleted = true,
      ),
    );

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Hide'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);

    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();
    expect(hidden, isTrue);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets('tapping a tagged name calls onOpenMember', (tester) async {
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ActivityCard(
            post: _activity(
              tagged: [TaggedMember(uid: 'u1', name: 'Nayeem', studentId: '95')],
            ),
            currentUserUid: 'member',
            isAdmin: false,
            onLike: () {},
            onComment: () {},
            onOpenMember: (uid) => opened = uid,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Nayeem'));
    await tester.pump();
    expect(opened, 'u1');
  });

  testWidgets('member overflow has no Hide or Delete', (tester) async {
    await tester.pumpWidget(_host(_activity()));

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Hide'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Share'), findsOneWidget);
  });
}
