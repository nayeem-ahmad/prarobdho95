import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/app_navigator.dart';
import 'package:prarobdho95/models/poll.dart';
import 'package:prarobdho95/models/post.dart';
import 'package:prarobdho95/models/post_image_layout.dart';
import 'package:prarobdho95/models/post_text_background.dart';
import 'package:prarobdho95/screens/updates_screen.dart';
import 'package:prarobdho95/theme/app_theme.dart';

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
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 320,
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
  testWidgets('post card body is white so text stays readable', (tester) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    final card = tester.widget<Card>(find.byType(Card));
    expect(card.color, Colors.white);
  });

  testWidgets('web poll card without an image keeps the author near the top', (
    tester,
  ) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    final cardTop = tester.getTopLeft(find.byType(DesktopPostCard)).dy;
    final authorTop = tester.getTopLeft(find.text('Nayeem Ahmad')).dy;

    expect(authorTop - cardTop, lessThan(60));
  });

  testWidgets('web poll card shows the poll options on the card', (
    tester,
  ) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    expect(find.text('Yes, I am in'), findsOneWidget);
    expect(find.text('Maybe'), findsOneWidget);
  });

  testWidgets('web poll card keeps likes just under the poll', (tester) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    final optionBottom = tester.getBottomLeft(find.text('Maybe')).dy;
    final likeTop = tester.getTopLeft(find.byIcon(Icons.favorite_border)).dy;
    expect(likeTop - optionBottom, lessThan(120));

    final cardBottom = tester.getBottomLeft(find.byType(Card)).dy;
    final likeBottom = tester
        .getBottomLeft(find.byIcon(Icons.favorite_border))
        .dy;
    expect(cardBottom - likeBottom, lessThan(24));
  });

  testWidgets('member sees Share on the post menu', (tester) async {
    await tester.pumpWidget(_cardHost(_pollPost()));

    expect(find.byTooltip('Post options'), findsOneWidget);
    await tester.tap(find.byTooltip('Post options'));
    await tester.pumpAndSettle();

    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('tapping the card opens the post path', (tester) async {
    String? opened;
    AppNavigator.goPath = (path) => opened = path;
    addTearDown(() => AppNavigator.goPath = null);

    await tester.pumpWidget(_cardHost(_pollPost()));
    await tester.tap(find.text('Nayeem Ahmad'));
    await tester.pump();

    expect(opened, '/posts/p1');
  });

  testWidgets('desktop card with three imageUrls shows a collage', (
    tester,
  ) async {
    await tester.pumpWidget(
      _cardHost(
        Post(
          id: 'p1',
          authorUid: 'author',
          authorName: 'Nayeem Ahmad',
          text: 'Picnic photos',
          imageUrls: const [
            'https://example.com/a.jpg',
            'https://example.com/b.jpg',
            'https://example.com/c.jpg',
          ],
          imageLayout: PostImageLayout.heroLeft,
          createdAt: DateTime.now(),
        ),
      ),
    );

    expect(find.byKey(const Key('post-collage')), findsOneWidget);
    expect(find.byKey(const Key('post-bg-canvas')), findsNothing);
  });

  testWidgets('desktop card with textBackground shows a canvas', (tester) async {
    await tester.pumpWidget(
      _cardHost(
        Post(
          id: 'p1',
          authorUid: 'author',
          authorName: 'Nayeem Ahmad',
          text: 'Happy reunion!',
          textBackground: const PostTextBackground(
            kind: PostTextBackgroundKind.color,
            id: 'terracotta',
          ),
          createdAt: DateTime.now(),
        ),
      ),
    );

    expect(find.byKey(const Key('post-bg-canvas')), findsOneWidget);
    expect(find.byKey(const Key('post-collage')), findsNothing);
    expect(find.text('Happy reunion!'), findsOneWidget);
  });
}
