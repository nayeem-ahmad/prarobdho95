import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/suggestion.dart';

Suggestion suggestion({
  String id = 's1',
  String authorUid = 'u1',
  String authorName = 'Nayeem',
  String text = 'Hold a reunion in Dhaka',
  DateTime? createdAt,
  List<String> upvotedBy = const [],
  SuggestionStatus status = SuggestionStatus.open,
}) {
  return Suggestion(
    id: id,
    authorUid: authorUid,
    authorName: authorName,
    text: text,
    createdAt: createdAt ?? DateTime(2026, 12, 14, 10),
    upvotedBy: upvotedBy,
    status: status,
  );
}

void main() {
  test('empty and whitespace suggestion text is rejected', () {
    expect(Suggestion.validateText(null), 'Enter a suggestion');
    expect(Suggestion.validateText(''), 'Enter a suggestion');
    expect(Suggestion.validateText('   '), 'Enter a suggestion');
  });

  test('trimmed suggestion text up to 1000 characters is accepted', () {
    expect(Suggestion.validateText('  Reunion this winter  '), isNull);
    expect(Suggestion.validateText('a' * 1000), isNull);
    expect(
      Suggestion.validateText('a' * 1001),
      'Keep it under 1000 characters',
    );
  });

  test('upvote helpers use the upvotedBy list', () {
    final item = suggestion(upvotedBy: const ['u2', 'u3']);
    expect(item.upvoteCount, 2);
    expect(item.isUpvotedBy('u2'), isTrue);
    expect(item.isUpvotedBy('u1'), isFalse);
    expect(item.isOpen, isTrue);
    expect(item.isDone, isFalse);
  });

  test('done items stay marked done', () {
    final item = suggestion(status: SuggestionStatus.done);
    expect(item.isOpen, isFalse);
    expect(item.isDone, isTrue);
  });

  test('author can delete an open suggestion; only admin can delete a done one', () {
    final openOwn = suggestion(authorUid: 'u1');
    final doneOwn = suggestion(authorUid: 'u1', status: SuggestionStatus.done);
    expect(openOwn.canDelete(uid: 'u1', isAdmin: false), isTrue);
    expect(openOwn.canDelete(uid: 'u2', isAdmin: false), isFalse);
    expect(doneOwn.canDelete(uid: 'u1', isAdmin: false), isFalse);
    expect(doneOwn.canDelete(uid: 'u2', isAdmin: true), isTrue);
  });

  test('ranked list puts open items first, then most upvotes, then newest', () {
    final doneHigh = suggestion(
      id: 'done',
      status: SuggestionStatus.done,
      upvotedBy: const ['a', 'b', 'c', 'd'],
      createdAt: DateTime(2026, 12, 14, 12),
    );
    final openLow = suggestion(
      id: 'open-low',
      upvotedBy: const ['a'],
      createdAt: DateTime(2026, 12, 14, 13),
    );
    final openHighOlder = suggestion(
      id: 'open-high-old',
      upvotedBy: const ['a', 'b', 'c'],
      createdAt: DateTime(2026, 12, 10, 9),
    );
    final openHighNewer = suggestion(
      id: 'open-high-new',
      upvotedBy: const ['a', 'b', 'c'],
      createdAt: DateTime(2026, 12, 12, 9),
    );

    expect(
      Suggestion.ranked([doneHigh, openLow, openHighOlder, openHighNewer])
          .map((s) => s.id),
      ['open-high-new', 'open-high-old', 'open-low', 'done'],
    );
  });

  test('admin comment line shows name and date time', () {
    final comment = SuggestionComment(
      id: 'c1',
      suggestionId: 's1',
      authorUid: 'admin1',
      authorName: 'Tamanna',
      text: "We'll look at venues this month.",
      createdAt: DateTime(2026, 12, 14, 10, 32),
    );
    expect(comment.formattedDateTime, '14 Dec, 10:32 AM');
    expect(comment.displayLine, 'Tamanna · 14 Dec, 10:32 AM');
  });
}
