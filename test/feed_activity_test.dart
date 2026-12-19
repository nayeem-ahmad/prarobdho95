import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/app_settings.dart';
import 'package:prarobdho95/models/feed_activity.dart';

void main() {
  test('joined text includes department and omits empty department', () {
    expect(
      FeedActivity.joinedText(name: 'Nayeem', department: 'EEE'),
      'Welcome Nayeem (EEE) to Prarobdho 95!',
    );
    expect(
      FeedActivity.joinedText(name: 'Nayeem', department: ''),
      'Welcome Nayeem to Prarobdho 95!',
    );
    expect(
      FeedActivity.joinedText(name: '', department: 'CSE'),
      'Welcome A member (CSE) to Prarobdho 95!',
    );
  });

  test('grouped joined text lists two names or two plus others', () {
    expect(
      FeedActivity.groupedJoinedText(['Aisha']),
      'Welcome Aisha to Prarobdho 95!',
    );
    expect(
      FeedActivity.groupedJoinedText(['Aisha', 'Karim']),
      'Welcome Aisha and Karim who joined today!',
    );
    expect(
      FeedActivity.groupedJoinedText(['Aisha', 'Karim', 'Lina', 'Omar', 'Rafi']),
      'Welcome Aisha, Karim, and 3 others who joined today!',
    );
  });

  test('photo, updated, and milestone copy', () {
    expect(FeedActivity.photoText('Nayeem'), 'Nayeem added a profile photo.');
    expect(FeedActivity.updatedText('Nayeem'), 'Nayeem updated their profile.');
    expect(
      FeedActivity.milestoneTotalText(60),
      'Prarobdho 95 just reached 60 members!',
    );
    expect(
      FeedActivity.milestoneDeptText('EEE', 10),
      'EEE just crossed 10 members on the portal!',
    );
  });

  test('publicName strips email and phone', () {
    expect(FeedActivity.publicName('nayeem@example.com'), 'A member');
    expect(FeedActivity.publicName('01712345678'), 'A member');
    expect(FeedActivity.publicName('Nayeem'), 'Nayeem');
  });

  test('templates never look private', () {
    const samples = [
      'Welcome Nayeem (EEE) to Prarobdho 95!',
      'Nayeem added a profile photo.',
      'Nayeem updated their profile.',
      'Prarobdho 95 just reached 60 members!',
      'EEE just crossed 10 members on the portal!',
    ];
    for (final text in samples) {
      expect(FeedActivity.textLooksPrivate(text), isFalse, reason: text);
    }
    expect(FeedActivity.textLooksPrivate('Call 01712345678'), isTrue);
    expect(FeedActivity.textLooksPrivate('Hi nayeem@example.com'), isTrue);
  });

  test('deterministic ids stay stable inside a bucket', () {
    final a = DateTime.utc(2026, 12, 19, 10);
    final b = DateTime.utc(2026, 12, 19, 20);
    final nextDay = DateTime.utc(2026, 12, 20, 10);
    expect(FeedActivity.joinedDocId('u1'), 'activity_joined_u1');
    expect(FeedActivity.photoDocId('u1'), 'activity_photo_u1');
    expect(
      FeedActivity.updatedDocId('u1', a, 24),
      FeedActivity.updatedDocId('u1', b, 24),
    );
    expect(
      FeedActivity.updatedDocId('u1', a, 24),
      isNot(FeedActivity.updatedDocId('u1', nextDay, 24)),
    );
    expect(
      FeedActivity.joinedGroupDocId(a, 24),
      FeedActivity.joinedGroupDocId(b, 24),
    );
    expect(
      FeedActivity.milestoneTotalDocId(60),
      'activity_milestone_total_60',
    );
    expect(
      FeedActivity.milestoneDeptDocId('EEE', 10),
      'activity_milestone_EEE_10',
    );
  });

  test('first photo vs later photo change', () {
    expect(FeedActivity.isFirstPhoto(null, 'https://img/a.jpg'), isTrue);
    expect(FeedActivity.isFirstPhoto('', 'https://img/a.jpg'), isTrue);
    expect(
      FeedActivity.isFirstPhoto('https://img/a.jpg', 'https://img/b.jpg'),
      isFalse,
    );
    expect(
      FeedActivity.isPhotoChange('https://img/a.jpg', 'https://img/b.jpg'),
      isTrue,
    );
    expect(FeedActivity.isPhotoChange('', ''), isFalse);
  });

  test('meaningful profile change ignores phone and hall', () {
    expect(
      FeedActivity.isMeaningfulProfileChange(
        {'phoneNumber': '017', 'company': 'Acme'},
        {'phoneNumber': '018', 'company': 'Acme'},
      ),
      isFalse,
    );
    expect(
      FeedActivity.isMeaningfulProfileChange(
        {'company': 'Acme', 'phoneNumber': '017'},
        {'company': 'Globex', 'phoneNumber': '017'},
      ),
      isTrue,
    );
    expect(
      FeedActivity.isMeaningfulProfileChange(
        {'country': 'Bangladesh'},
        {'country': 'Canada'},
      ),
      isTrue,
    );
  });

  test('statsAfterIncrement bumps total and department', () {
    final next = FeedActivity.statsAfterIncrement(
      currentTotal: 9,
      currentDepartmentCount: 4,
      department: 'EEE',
    );
    expect(next.total, 10);
    expect(next.departmentCount, 5);

    final empty = FeedActivity.statsAfterIncrement(
      currentTotal: 9,
      currentDepartmentCount: 4,
      department: '',
    );
    expect(empty.total, 10);
    expect(empty.departmentCount, 0);
  });

  test('milestone hits every N after zero', () {
    expect(FeedActivity.isMilestone(0, 10), isFalse);
    expect(FeedActivity.isMilestone(9, 10), isFalse);
    expect(FeedActivity.isMilestone(10, 10), isTrue);
    expect(FeedActivity.isMilestone(20, 10), isTrue);
    expect(FeedActivity.isMilestone(10, 5), isTrue);
  });

  test('enabledFor honors master and per-type defaults', () {
    const defaults = AppSettings.defaults;
    expect(FeedActivity.enabledFor(defaults, FeedActivityType.joined), isTrue);
    expect(FeedActivity.enabledFor(defaults, FeedActivityType.photo), isTrue);
    expect(
      FeedActivity.enabledFor(defaults, FeedActivityType.updated),
      isFalse,
    );
    expect(
      FeedActivity.enabledFor(defaults, FeedActivityType.milestone),
      isFalse,
    );

    final off = AppSettings.fromMap({'feedActivityEnabled': false});
    expect(FeedActivity.enabledFor(off, FeedActivityType.joined), isFalse);

    final updatedOn = AppSettings.fromMap({'activityProfileUpdated': true});
    expect(
      FeedActivity.enabledFor(updatedOn, FeedActivityType.updated),
      isTrue,
    );
  });
}
