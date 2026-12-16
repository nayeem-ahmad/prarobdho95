import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/app_settings.dart';

void main() {
  test('empty map equals today defaults', () {
    final settings = AppSettings.fromMap(null);
    expect(settings.callingEnabled, isTrue);
    expect(settings.messagingEnabled, isTrue);
    expect(settings.membersCanPost, isFalse);
    expect(settings.sideColumnWidth, 320);
    expect(settings.twoColumnMinWindowWidth, 1400);
    expect(settings.maxFeedColumns, 2);
    expect(settings.threeColumnMinWindowWidth, 1800);
    expect(AppSettings.fromMap({}), equals(settings));
  });

  test('true posting and false calling round-trip', () {
    final settings = AppSettings.fromMap({
      'callingEnabled': false,
      'messagingEnabled': false,
      'membersCanPost': true,
      'sideColumnWidth': 280,
      'twoColumnMinWindowWidth': 1200,
      'maxFeedColumns': 3,
      'threeColumnMinWindowWidth': 1700,
    });
    expect(settings.callingEnabled, isFalse);
    expect(settings.messagingEnabled, isFalse);
    expect(settings.membersCanPost, isTrue);
    expect(settings.sideColumnWidth, 280);
    expect(settings.maxFeedColumns, 3);
    expect(AppSettings.fromMap(settings.toMap()).membersCanPost, isTrue);
    expect(AppSettings.fromMap(settings.toMap()).callingEnabled, isFalse);
    expect(AppSettings.fromMap(settings.toMap()).messagingEnabled, isFalse);
  });

  test('clamps side width, max columns, and breakpoints', () {
    expect(AppSettings.fromMap({'sideColumnWidth': 100}).sideColumnWidth, 240);
    expect(AppSettings.fromMap({'sideColumnWidth': 900}).sideColumnWidth, 480);
    expect(AppSettings.fromMap({'maxFeedColumns': 0}).maxFeedColumns, 1);
    expect(AppSettings.fromMap({'maxFeedColumns': 9}).maxFeedColumns, 3);
    expect(
      AppSettings.fromMap({'twoColumnMinWindowWidth': 400}).twoColumnMinWindowWidth,
      900,
    );
    final crossed = AppSettings.fromMap({
      'twoColumnMinWindowWidth': 1600,
      'threeColumnMinWindowWidth': 1200,
    });
    expect(crossed.threeColumnMinWindowWidth, 1600);
  });
}
