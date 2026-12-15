import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/poll.dart';
import 'package:prarobdho95/models/post.dart';
import 'package:prarobdho95/screens/updates_screen.dart';

Post _pollPost({String? imageUrl}) {
  return Post(
    id: 'p1',
    authorUid: 'author',
    authorName: 'Nayeem Ahmad',
    text: 'Who joining the picnic this year?',
    imageUrl: imageUrl,
    createdAt: DateTime.now(),
    poll: const Poll(
      options: [
        PollOption(id: 'a', text: 'Yes, I am in', createdByUid: 'author'),
        PollOption(id: 'b', text: 'Maybe', createdByUid: 'author'),
      ],
    ),
  );
}

Widget _cardHost(Post post) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          height: 427,
          child: DesktopPostCard(
            post: post,
            currentUserUid: 'member',
            isAdmin: false,
            onLike: () {},
            onComment: () {},
            onEdit: () {},
            onDelete: () {},
            onVotePoll: (_) {},
            onAddPollOption: (_) {},
            onClosePoll: () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('web poll card without an image keeps the author near the top',
      (tester) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    final cardTop = tester.getTopLeft(find.byType(DesktopPostCard)).dy;
    final authorTop = tester.getTopLeft(find.text('Nayeem Ahmad')).dy;

    expect(authorTop - cardTop, lessThan(60));
  });

  testWidgets('web poll card shows the poll options on the card',
      (tester) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    expect(find.text('Yes, I am in'), findsOneWidget);
    expect(find.text('Maybe'), findsOneWidget);
  });
}
