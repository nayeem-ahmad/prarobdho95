import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post.dart';
import 'package:prarobdho95/models/post_image_layout.dart';
import 'package:prarobdho95/models/post_text_background.dart';
import 'package:prarobdho95/services/post_service.dart';

Post postAt(DateTime createdAt) => Post(
      id: 'p1',
      authorUid: 'u1',
      authorName: 'A',
      text: 'Hello',
      createdAt: createdAt,
    );

void main() {
  test('isScheduled is true only after now', () {
    final now = DateTime(2026, 12, 14, 12, 0);
    expect(postAt(DateTime(2026, 12, 14, 11, 59)).isScheduled(now), isFalse);
    expect(postAt(now).isScheduled(now), isFalse);
    expect(postAt(DateTime(2026, 12, 14, 12, 1)).isScheduled(now), isTrue);
  });

  test('scheduledSubtitle uses day month and 12-hour time', () {
    expect(
      postAt(DateTime(2026, 12, 20, 9, 0)).scheduledSubtitle,
      'Goes live 20 Dec, 9:00 AM',
    );
    expect(
      postAt(DateTime(2026, 12, 20, 21, 5)).scheduledSubtitle,
      'Goes live 20 Dec, 9:05 PM',
    );
    expect(
      postAt(DateTime(2026, 12, 20, 0, 0)).scheduledSubtitle,
      'Goes live 20 Dec, 12:00 AM',
    );
    expect(
      postAt(DateTime(2026, 12, 20, 12, 0)).scheduledSubtitle,
      'Goes live 20 Dec, 12:00 PM',
    );
  });

  test('regular posts are visible and not activity', () {
    final post = postAt(DateTime(2026, 12, 19));
    expect(post.isActivity, isFalse);
    expect(post.visibleInFeed, isTrue);
    expect(post.toFirestore().containsKey('postType'), isFalse);
    expect(post.toFirestore().containsKey('hidden'), isFalse);
  });

  test('feed page keeps hasMore when a hidden card is in the queried page', () {
    Post item(String id, {bool hidden = false}) => Post(
          id: id,
          authorUid: 'system',
          authorName: 'Prarobdho 95',
          text: 'Hello',
          createdAt: DateTime(2026, 12, 19),
          postType: hidden ? 'member_activity' : null,
          hidden: hidden,
        );
    final queried = [
      for (var i = 0; i < 9; i++) item('p$i'),
      item('activity_hidden', hidden: true),
    ];
    final page = FeedPage.fromQueried(queried, 10);
    expect(page.posts.length, 9);
    expect(page.posts.every((post) => post.visibleInFeed), isTrue);
    expect(page.hasMore, isTrue);
    expect(page.cursorId, 'activity_hidden');
  });

  test('activity notify uid is the linked member, not system', () {
    final joined = Post(
      id: 'activity_joined_u1',
      authorUid: 'system',
      authorName: 'Prarobdho 95',
      text: 'Welcome Nayeem to Prarobdho 95!',
      createdAt: DateTime(2026, 12, 19),
      postType: 'member_activity',
      activityType: 'joined',
      linkedMemberUid: 'u1',
    );
    expect(joined.notifyUid, 'u1');
    expect(postAt(DateTime(2026, 12, 19)).notifyUid, 'u1');
    final milestone = Post(
      id: 'activity_milestone_total_10',
      authorUid: 'system',
      authorName: 'Prarobdho 95',
      text: 'Prarobdho 95 just reached 10 members!',
      createdAt: DateTime(2026, 12, 19),
      postType: 'member_activity',
      activityType: 'milestone',
      linkedMemberUid: '',
    );
    expect(milestone.notifyUid, isNull);
  });

  test('member_activity hidden post is activity and hidden from feed', () {
    final post = Post(
      id: 'activity_joined_u1',
      authorUid: 'system',
      authorName: 'Prarobdho 95',
      text: 'Welcome Nayeem (EEE) to Prarobdho 95!',
      createdAt: DateTime(2026, 12, 19),
      postType: 'member_activity',
      activityType: 'joined',
      linkedMemberUid: 'u1',
      hidden: true,
    );
    expect(post.isActivity, isTrue);
    expect(post.visibleInFeed, isFalse);
    expect(post.toFirestore()['postType'], 'member_activity');
    expect(post.toFirestore()['activityType'], 'joined');
    expect(post.toFirestore()['linkedMemberUid'], 'u1');
    expect(post.toFirestore()['hidden'], isTrue);
    expect(
      post.copyWith(hidden: false).visibleInFeed,
      isTrue,
    );
  });

  test('shouldSendTagNotifications is false for future createdAt', () {
    final now = DateTime(2026, 12, 14, 12, 0);
    expect(PostService.shouldSendTagNotifications(now, now: now), isTrue);
    expect(
      PostService.shouldSendTagNotifications(
        now.subtract(const Duration(minutes: 1)),
        now: now,
      ),
      isTrue,
    );
    expect(
      PostService.shouldSendTagNotifications(
        now.add(const Duration(minutes: 1)),
        now: now,
      ),
      isFalse,
    );
  });

  test('displayImageUrls prefers imageUrls then falls back to imageUrl', () {
    final multi = Post(
      id: 'p1',
      authorUid: 'u1',
      authorName: 'A',
      text: 'Hello',
      imageUrl: 'https://old.example/one.jpg',
      imageUrls: const [
        'https://new.example/a.jpg',
        'https://new.example/b.jpg',
      ],
      createdAt: DateTime(2026, 12, 30),
    );
    expect(multi.displayImageUrls, [
      'https://new.example/a.jpg',
      'https://new.example/b.jpg',
    ]);
    expect(
      postAt(DateTime(2026, 12, 30)).copyWith(imageUrl: 'https://only.jpg')
          .displayImageUrls,
      ['https://only.jpg'],
    );
    expect(postAt(DateTime(2026, 12, 30)).displayImageUrls, isEmpty);
  });

  test('toFirestore writes imageUrl as the first of imageUrls', () {
    final post = Post(
      id: 'p1',
      authorUid: 'u1',
      authorName: 'A',
      text: 'Hello',
      imageUrls: const [
        'https://cdn.example/a.jpg',
        'https://cdn.example/b.jpg',
      ],
      imageLayout: PostImageLayout.heroLeft,
      textBackground: const PostTextBackground(
        kind: PostTextBackgroundKind.color,
        id: 'terracotta',
      ),
      createdAt: DateTime(2026, 12, 30),
    );
    final map = post.toFirestore();
    expect(map['imageUrl'], 'https://cdn.example/a.jpg');
    expect(map['imageUrls'], [
      'https://cdn.example/a.jpg',
      'https://cdn.example/b.jpg',
    ]);
    expect(map['imageLayout'], 'heroLeft');
    expect(map['textBackground'], {'kind': 'color', 'id': 'terracotta'});
  });

  test('fromMap reads imageUrls, layout, and textBackground', () {
    final post = Post.fromMap('p1', {
      'authorUid': 'u1',
      'authorName': 'A',
      'text': 'Hi',
      'imageUrl': 'https://cdn.example/a.jpg',
      'imageUrls': [
        'https://cdn.example/a.jpg',
        'https://cdn.example/b.jpg',
      ],
      'imageLayout': 'split',
      'textBackground': {'kind': 'template', 'id': 'sunrise'},
      'createdAt': DateTime(2026, 12, 30),
      'likedBy': <String>[],
      'commentsCount': 0,
    });
    expect(post.imageUrls, [
      'https://cdn.example/a.jpg',
      'https://cdn.example/b.jpg',
    ]);
    expect(post.imageLayout, PostImageLayout.split);
    expect(post.textBackground?.id, 'sunrise');
  });
}
