import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/app_settings.dart';

void main() {
  test('empty map equals today defaults', () {
    final settings = AppSettings.fromMap(null);
    expect(settings.callingEnabled, isTrue);
    expect(settings.callingEnabledOnWeb, isFalse);
    expect(settings.messagingEnabled, isTrue);
    expect(settings.membersCanPost, isFalse);
    expect(settings.sideColumnWidth, 320);
    expect(settings.twoColumnMinWindowWidth, 1400);
    expect(settings.maxFeedColumns, 2);
    expect(settings.threeColumnMinWindowWidth, 1800);
    expect(settings.feedbackVoteLimit, 3);
    expect(settings.feedActivityEnabled, isTrue);
    expect(settings.activityNewMember, isTrue);
    expect(settings.activityPhoto, isTrue);
    expect(settings.activityPhotoOnUpdate, isFalse);
    expect(settings.activityProfileUpdated, isFalse);
    expect(settings.activityMilestones, isFalse);
    expect(settings.activityNewMemberGrouped, isFalse);
    expect(settings.activityGroupWindowHours, 24);
    expect(settings.activityProfileCooldownHours, 24);
    expect(settings.activityMilestoneTotalStep, 10);
    expect(settings.activityMilestoneDeptStep, 5);
    expect(AppSettings.fromMap({}), equals(settings));
  });

  test('true posting and false calling round-trip', () {
    final settings = AppSettings.fromMap({
      'callingEnabled': false,
      'callingEnabledOnWeb': true,
      'messagingEnabled': false,
      'membersCanPost': true,
      'sideColumnWidth': 280,
      'twoColumnMinWindowWidth': 1200,
      'maxFeedColumns': 3,
      'threeColumnMinWindowWidth': 1700,
    });
    expect(settings.callingEnabled, isFalse);
    expect(settings.callingEnabledOnWeb, isTrue);
    expect(settings.messagingEnabled, isFalse);
    expect(settings.membersCanPost, isTrue);
    expect(settings.sideColumnWidth, 280);
    expect(settings.maxFeedColumns, 3);
    expect(AppSettings.fromMap(settings.toMap()).membersCanPost, isTrue);
    expect(AppSettings.fromMap(settings.toMap()).callingEnabled, isFalse);
    expect(AppSettings.fromMap(settings.toMap()).callingEnabledOnWeb, isTrue);
    expect(AppSettings.fromMap(settings.toMap()).messagingEnabled, isFalse);
  });

  test('callingEnabledForClient follows app vs web flags', () {
    final appOnWebOff = AppSettings.fromMap(null);
    expect(appOnWebOff.callingEnabledForClient(isWeb: false), isTrue);
    expect(appOnWebOff.callingEnabledForClient(isWeb: true), isFalse);
    expect(appOnWebOff.callingEnabledAnywhere, isTrue);
    expect(
      appOnWebOff.incomingAction(isWeb: true),
      CallIncomingAction.ignore,
    );
    expect(
      appOnWebOff.incomingAction(isWeb: false),
      CallIncomingAction.present,
    );

    final webOn = AppSettings.fromMap({
      'callingEnabled': false,
      'callingEnabledOnWeb': true,
    });
    expect(webOn.callingEnabledForClient(isWeb: true), isTrue);
    expect(webOn.callingEnabledForClient(isWeb: false), isFalse);
    expect(webOn.incomingAction(isWeb: true), CallIncomingAction.present);
    expect(webOn.incomingAction(isWeb: false), CallIncomingAction.ignore);

    final bothOff = AppSettings.fromMap({
      'callingEnabled': false,
      'callingEnabledOnWeb': false,
    });
    expect(bothOff.callingEnabledAnywhere, isFalse);
    expect(bothOff.incomingAction(isWeb: true), CallIncomingAction.markMissed);
    expect(bothOff.incomingAction(isWeb: false), CallIncomingAction.markMissed);
  });

  test('feedback vote limit defaults to 3 and round-trips', () {
    expect(AppSettings.fromMap(null).feedbackVoteLimit, 3);
    expect(
      AppSettings.fromMap({'feedbackVoteLimit': 5}).feedbackVoteLimit,
      5,
    );
    expect(
      AppSettings.fromMap({'feedbackVoteLimit': 5}).toMap()['feedbackVoteLimit'],
      5,
    );
  });

  test('feedback vote limit clamps to 1 through 10', () {
    expect(AppSettings.fromMap({'feedbackVoteLimit': 0}).feedbackVoteLimit, 1);
    expect(AppSettings.fromMap({'feedbackVoteLimit': 99}).feedbackVoteLimit, 10);
  });

  test('feed activity flags round-trip and clamp', () {
    final settings = AppSettings.fromMap({
      'feedActivityEnabled': false,
      'activityNewMember': false,
      'activityPhoto': false,
      'activityPhotoOnUpdate': true,
      'activityProfileUpdated': true,
      'activityMilestones': true,
      'activityNewMemberGrouped': true,
      'activityGroupWindowHours': 6,
      'activityProfileCooldownHours': 12,
      'activityMilestoneTotalStep': 20,
      'activityMilestoneDeptStep': 8,
    });
    expect(settings.feedActivityEnabled, isFalse);
    expect(settings.activityNewMemberGrouped, isTrue);
    expect(settings.activityProfileCooldownHours, 12);
    expect(
      AppSettings.fromMap(settings.toMap()).activityMilestones,
      isTrue,
    );
    expect(
      AppSettings.fromMap({'activityGroupWindowHours': 0})
          .activityGroupWindowHours,
      1,
    );
    expect(
      AppSettings.fromMap({'activityGroupWindowHours': 99})
          .activityGroupWindowHours,
      48,
    );
    expect(
      AppSettings.fromMap({'activityProfileCooldownHours': 0})
          .activityProfileCooldownHours,
      1,
    );
    expect(
      AppSettings.fromMap({'activityProfileCooldownHours': 999})
          .activityProfileCooldownHours,
      168,
    );
    expect(
      AppSettings.fromMap({'activityMilestoneTotalStep': 1})
          .activityMilestoneTotalStep,
      5,
    );
    expect(
      AppSettings.fromMap({'activityMilestoneDeptStep': 1})
          .activityMilestoneDeptStep,
      2,
    );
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
