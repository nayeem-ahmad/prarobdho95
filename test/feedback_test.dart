import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/feedback.dart';
import 'package:prarobdho95/utils/feedback_markdown.dart';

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

  test('missing description reads as empty', () {
    final fromMap = FeedbackItem.fromMap('s1', {
      'authorUid': 'u1',
      'authorName': 'Nayeem',
      'text': 'Add a blood-donor filter',
      'type': 'bugFix',
    });
    expect(fromMap.description, '');
    expect(fromMap.hasDescription, isFalse);

    final withDescription = FeedbackItem.fromMap('s2', {
      'authorUid': 'u1',
      'authorName': 'Nayeem',
      'text': 'Add a blood-donor filter',
      'description': 'Need it before reunion',
      'type': 'bugFix',
    });
    expect(withDescription.description, 'Need it before reunion');
    expect(withDescription.hasDescription, isTrue);
    expect(withDescription.toMap()['description'], 'Need it before reunion');
  });

  test('validateTitle rejects empty and over 120', () {
    expect(FeedbackItem.validateTitle(null), 'Enter a title');
    expect(FeedbackItem.validateTitle(''), 'Enter a title');
    expect(FeedbackItem.validateTitle('   '), 'Enter a title');
    expect(FeedbackItem.validateTitle('  Add a filter  '), isNull);
    expect(FeedbackItem.validateTitle('a' * 120), isNull);
    expect(
      FeedbackItem.validateTitle('a' * 121),
      'Keep the title under 120 characters',
    );
  });

  test('validateDescription allows empty and rejects over 4000', () {
    expect(FeedbackItem.validateDescription(null), isNull);
    expect(FeedbackItem.validateDescription(''), isNull);
    expect(FeedbackItem.validateDescription('   '), isNull);
    expect(FeedbackItem.validateDescription('Need it before reunion'), isNull);
    expect(FeedbackItem.validateDescription('a' * 4000), isNull);
    expect(
      FeedbackItem.validateDescription('a' * 4001),
      'Keep the description under 4000 characters',
    );
  });

  test('plainText strips markdown markers', () {
    expect(
      FeedbackMarkdown.plainText('**bold** donor filter'),
      'bold donor filter',
    );
    expect(
      FeedbackMarkdown.plainText('[link](https://example.com) and *italic*'),
      'link and italic',
    );
    expect(
      FeedbackMarkdown.plainText('- first\n- second'),
      'first second',
    );
  });

  test('wrap inserts markers around the selection', () {
    final controller = TextEditingController(text: 'bold donor');
    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
    FeedbackMarkdown.wrap(controller, left: '**', right: '**');
    expect(controller.text, '**bold** donor');
    expect(controller.selection.baseOffset, 6);
    expect(controller.selection.extentOffset, 6);
  });

  test('toggleList prefixes the current line with "- "', () {
    final controller = TextEditingController(text: 'first\nsecond');
    controller.selection = const TextSelection.collapsed(offset: 8);
    FeedbackMarkdown.toggleList(controller);
    expect(controller.text, 'first\n- second');
  });

  test('toggleList prefixes the first line when the cursor is at the start', () {
    final controller = TextEditingController(text: 'first');
    controller.selection = const TextSelection.collapsed(offset: 0);
    FeedbackMarkdown.toggleList(controller);
    expect(controller.text, '- first');
  });

  test('openUpvoteIds counts only open items this member voted', () {
    final items = [
      feedback(id: 'a', upvotedBy: const ['u1']),
      feedback(id: 'b', upvotedBy: const ['u1', 'u2']),
      feedback(
        id: 'c',
        upvotedBy: const ['u1'],
        status: FeedbackStatus.done,
      ),
      feedback(id: 'd', upvotedBy: const ['u2']),
    ];
    expect(FeedbackItem.openUpvoteIds('u1', items), ['a', 'b']);
  });

  test('canAddUpvote allows a third vote and blocks a fourth', () {
    final items = [
      feedback(id: 'a', upvotedBy: const ['u1']),
      feedback(id: 'b', upvotedBy: const ['u1']),
      feedback(id: 'c'),
      feedback(id: 'd'),
    ];
    expect(
      FeedbackItem.canAddUpvote(
        uid: 'u1',
        feedbackId: 'c',
        items: items,
        limit: 3,
      ),
      isTrue,
    );
    expect(
      FeedbackItem.canAddUpvote(
        uid: 'u1',
        feedbackId: 'd',
        items: [
          ...items.take(2),
          feedback(id: 'c', upvotedBy: const ['u1']),
          feedback(id: 'd'),
        ],
        limit: 3,
      ),
      isFalse,
    );
  });

  test('canAddUpvote still allows unvote at the cap', () {
    final items = [
      feedback(id: 'a', upvotedBy: const ['u1']),
      feedback(id: 'b', upvotedBy: const ['u1']),
      feedback(id: 'c', upvotedBy: const ['u1']),
    ];
    expect(
      FeedbackItem.canAddUpvote(
        uid: 'u1',
        feedbackId: 'b',
        items: items,
        limit: 3,
      ),
      isTrue,
    );
  });

  test('canAddUpvote rejects a new vote on Done', () {
    expect(
      FeedbackItem.canAddUpvote(
        uid: 'u1',
        feedbackId: 'done',
        items: [feedback(id: 'done', status: FeedbackStatus.done)],
        limit: 3,
      ),
      isFalse,
    );
  });

  test('vote budget copy uses the live limit', () {
    expect(
      FeedbackItem.votesUsedLabel(used: 2, limit: 3),
      '2 of 3 votes used',
    );
    expect(
      FeedbackItem.voteLimitReachedMessage(3),
      "You've used your 3 votes. Remove one to vote for this.",
    );
  });
}
