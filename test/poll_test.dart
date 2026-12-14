import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/poll.dart';

PollOption option(String id, String text, {List<String> voters = const []}) =>
    PollOption(id: id, text: text, createdByUid: 'author', voterUids: voters);

Poll twoOptions({
  bool allowMultiple = false,
  bool allowAddOptions = false,
  bool closed = false,
  DateTime? closesAt,
  List<String> aVoters = const [],
  List<String> bVoters = const [],
}) =>
    Poll(
      allowMultiple: allowMultiple,
      allowAddOptions: allowAddOptions,
      closed: closed,
      closesAt: closesAt,
      options: [
        option('a', 'Friday', voters: aVoters),
        option('b', 'Saturday', voters: bVoters),
      ],
    );

void main() {
  test('isClosed is true when closed flag is set', () {
    expect(twoOptions(closed: true).isClosed(DateTime(2026, 12, 14)), isTrue);
    expect(twoOptions().isClosed(DateTime(2026, 12, 14)), isFalse);
  });

  test('isClosed is true when closesAt is not after now', () {
    final now = DateTime(2026, 12, 14, 12, 0);
    expect(
      twoOptions(closesAt: DateTime(2026, 12, 14, 11, 59)).isClosed(now),
      isTrue,
    );
    expect(twoOptions(closesAt: now).isClosed(now), isTrue);
    expect(
      twoOptions(closesAt: DateTime(2026, 12, 14, 12, 1)).isClosed(now),
      isFalse,
    );
  });

  test('single-select vote moves the voter to the chosen option', () {
    final voted = twoOptions(aVoters: ['u1']).vote(uid: 'u1', optionId: 'b');
    expect(voted.selectedOptionIds('u1'), {'b'});
    expect(voted.optionById('a')!.voterUids, isEmpty);
    expect(voted.optionById('b')!.voterUids, ['u1']);
  });

  test('single-select tap on the same option clears the vote', () {
    final voted = twoOptions(aVoters: ['u1']).vote(uid: 'u1', optionId: 'a');
    expect(voted.hasVoted('u1'), isFalse);
  });

  test('multi-select vote can select both options', () {
    final first = twoOptions(allowMultiple: true).vote(uid: 'u1', optionId: 'a');
    final both = first.vote(uid: 'u1', optionId: 'b');
    expect(both.selectedOptionIds('u1'), {'a', 'b'});
    final one = both.vote(uid: 'u1', optionId: 'a');
    expect(one.selectedOptionIds('u1'), {'b'});
  });

  test('vote throws when the poll is closed', () {
    expect(
      () => twoOptions(closed: true).vote(uid: 'u1', optionId: 'a'),
      throwsStateError,
    );
  });

  test('vote throws for an unknown option', () {
    expect(
      () => twoOptions().vote(uid: 'u1', optionId: 'nope'),
      throwsArgumentError,
    );
  });

  test('addOption appends until the cap of 10', () {
    var poll = twoOptions(allowAddOptions: true);
    for (var i = 2; i < 10; i++) {
      poll = poll.addOption(uid: 'u1', text: 'Option $i', id: 'o$i');
    }
    expect(poll.options, hasLength(10));
    expect(
      () => poll.addOption(uid: 'u1', text: 'Too many', id: 'o10'),
      throwsStateError,
    );
  });

  test('addOption is rejected when not allowed, closed, empty, or duplicate', () {
    expect(
      () => twoOptions().addOption(uid: 'u1', text: 'Sunday', id: 'c'),
      throwsStateError,
    );
    expect(
      () => twoOptions(allowAddOptions: true, closed: true)
          .addOption(uid: 'u1', text: 'Sunday', id: 'c'),
      throwsStateError,
    );
    expect(
      () => twoOptions(allowAddOptions: true)
          .addOption(uid: 'u1', text: '  ', id: 'c'),
      throwsArgumentError,
    );
    expect(
      () => twoOptions(allowAddOptions: true)
          .addOption(uid: 'u1', text: 'friday', id: 'c'),
      throwsStateError,
    );
  });

  test('close sets the closed flag', () {
    expect(twoOptions().close().closed, isTrue);
  });

  test('voterCount counts unique voters', () {
    final poll = twoOptions(
      allowMultiple: true,
      aVoters: ['u1', 'u2'],
      bVoters: ['u1', 'u3'],
    );
    expect(poll.voteCount, 4);
    expect(poll.voterCount, 3);
    expect(poll.shareOf('a'), 0.5);
    expect(twoOptions().shareOf('a'), 0);
  });

  test('validateForCreate requires 2 to 10 non-empty unique options', () {
    expect(Poll.validateForCreate(const []), 'Add at least 2 options');
    expect(Poll.validateForCreate(['Friday']), 'Add at least 2 options');
    expect(Poll.validateForCreate(['Friday', '']), 'Add at least 2 options');
    expect(Poll.validateForCreate(['Friday', 'Friday']), 'Options must be unique');
    expect(Poll.validateForCreate(['Friday', 'Saturday']), isNull);
    expect(
      Poll.validateForCreate(List.generate(11, (i) => 'Option $i')),
      'At most 10 options',
    );
  });

  test('toMap and fromMap round-trip poll fields', () {
    final original = twoOptions(
      allowMultiple: true,
      allowAddOptions: true,
      closesAt: DateTime.utc(2026, 12, 20, 18, 0),
      aVoters: ['u1'],
    );
    final restored = Poll.fromMap(original.toMap());
    expect(restored, isNotNull);
    expect(restored!.allowMultiple, isTrue);
    expect(restored.allowAddOptions, isTrue);
    expect(restored.closed, isFalse);
    expect(
      restored.closesAt!.millisecondsSinceEpoch,
      DateTime.utc(2026, 12, 20, 18, 0).millisecondsSinceEpoch,
    );
    expect(restored.options.first.text, 'Friday');
    expect(restored.options.first.voterUids, ['u1']);
    expect(Poll.fromMap(null), isNull);
    expect(Poll.fromMap({}), isNull);
  });
}
