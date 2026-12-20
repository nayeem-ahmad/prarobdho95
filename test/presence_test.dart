import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/presence.dart';

void main() {
  final now = DateTime.utc(2026, 12, 21, 12);

  test('lastSeen within 25s is fresh', () {
    expect(
      Presence.isFresh(now.subtract(const Duration(seconds: 10)), now),
      isTrue,
    );
    expect(
      Presence.isFresh(now.subtract(const Duration(seconds: 25)), now),
      isTrue,
    );
  });

  test('lastSeen older than 25s or missing is not fresh', () {
    expect(
      Presence.isFresh(now.subtract(const Duration(seconds: 26)), now),
      isFalse,
    );
    expect(Presence.isFresh(null, now), isFalse);
  });
}
