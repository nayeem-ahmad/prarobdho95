import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/feedback.dart';

FeedbackItem feedback({
  String id = 's1',
  String authorUid = 'u1',
  String authorName = 'Nayeem',
  String text = 'Hold a reunion in Dhaka',
  DateTime? createdAt,
  List<String> upvotedBy = const [],
  FeedbackStatus status = FeedbackStatus.open,
  FeedbackType type = FeedbackType.improvement,
}) {
  return FeedbackItem(
    id: id,
    authorUid: authorUid,
    authorName: authorName,
    text: text,
    type: type,
    createdAt: createdAt ?? DateTime(2026, 12, 14, 10),
    upvotedBy: upvotedBy,
    status: status,
  );
}

void main() {
  test('feedback types use the member-facing labels', () {
    expect(FeedbackType.bugFix.label, 'Bug Fix Request');
    expect(FeedbackType.improvement.label, 'Improvement Suggestion');
    expect(FeedbackType.featureRequest.label, 'New Feature Request');
    expect(FeedbackType.other.label, 'Other');
    expect(FeedbackType.values.map((type) => type.wire), [
      'bugFix',
      'improvement',
      'featureRequest',
      'other',
    ]);
  });

  test('missing or unknown type defaults to improvement', () {
    expect(FeedbackType.from(null), FeedbackType.improvement);
    expect(FeedbackType.from(''), FeedbackType.improvement);
    expect(FeedbackType.from('nope'), FeedbackType.improvement);
    expect(FeedbackType.from('featureRequest'), FeedbackType.featureRequest);
  });

  test('empty and whitespace feedback text is rejected', () {
    expect(FeedbackItem.validateText(null), 'Enter your feedback');
    expect(FeedbackItem.validateText(''), 'Enter your feedback');
    expect(FeedbackItem.validateText('   '), 'Enter your feedback');
  });

  test('trimmed feedback text up to 1000 characters is accepted', () {
    expect(FeedbackItem.validateText('  Reunion this winter  '), isNull);
    expect(FeedbackItem.validateText('a' * 1000), isNull);
    expect(
      FeedbackItem.validateText('a' * 1001),
      'Keep it under 1000 characters',
    );
  });

  test('upvote helpers use the upvotedBy list', () {
    final item = feedback(upvotedBy: const ['u2', 'u3']);
    expect(item.upvoteCount, 2);
    expect(item.isUpvotedBy('u2'), isTrue);
    expect(item.isUpvotedBy('u1'), isFalse);
    expect(item.isOpen, isTrue);
    expect(item.isDone, isFalse);
    expect(item.type, FeedbackType.improvement);
  });

  test('done items stay marked done', () {
    final item = feedback(status: FeedbackStatus.done);
    expect(item.isOpen, isFalse);
    expect(item.isDone, isTrue);
  });

  test('author can delete open feedback; only admin can delete a done item', () {
    final openOwn = feedback(authorUid: 'u1');
    final doneOwn = feedback(authorUid: 'u1', status: FeedbackStatus.done);
    expect(openOwn.canDelete(uid: 'u1', isAdmin: false), isTrue);
    expect(openOwn.canDelete(uid: 'u2', isAdmin: false), isFalse);
    expect(doneOwn.canDelete(uid: 'u1', isAdmin: false), isFalse);
    expect(doneOwn.canDelete(uid: 'u2', isAdmin: true), isTrue);
  });

  test('ranked list puts open items first, then most upvotes, then newest', () {
    final doneHigh = feedback(
      id: 'done',
      status: FeedbackStatus.done,
      upvotedBy: const ['a', 'b', 'c', 'd'],
      createdAt: DateTime(2026, 12, 14, 12),
    );
    final openLow = feedback(
      id: 'open-low',
      upvotedBy: const ['a'],
      createdAt: DateTime(2026, 12, 14, 13),
    );
    final openHighOlder = feedback(
      id: 'open-high-old',
      upvotedBy: const ['a', 'b', 'c'],
      createdAt: DateTime(2026, 12, 10, 9),
    );
    final openHighNewer = feedback(
      id: 'open-high-new',
      upvotedBy: const ['a', 'b', 'c'],
      createdAt: DateTime(2026, 12, 12, 9),
    );

    expect(
      FeedbackItem.ranked([doneHigh, openLow, openHighOlder, openHighNewer])
          .map((item) => item.id),
      ['open-high-new', 'open-high-old', 'open-low', 'done'],
    );
  });

  test('admin comment line shows name and date time', () {
    final comment = FeedbackComment(
      id: 'c1',
      feedbackId: 's1',
      authorUid: 'admin1',
      authorName: 'Tamanna',
      text: "We'll look at venues this month.",
      createdAt: DateTime(2026, 12, 14, 10, 32),
    );
    expect(comment.formattedDateTime, '14 Dec, 10:32 AM');
    expect(comment.displayLine, 'Tamanna · 14 Dec, 10:32 AM');
  });
}
