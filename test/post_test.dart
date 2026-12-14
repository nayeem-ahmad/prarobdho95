import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post.dart';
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
}
