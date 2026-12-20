enum CallIncomingAction { present, ignore, markMissed }

class AppSettings {
  static const defaults = AppSettings();

  static const minSideColumnWidth = 240.0;
  static const maxSideColumnWidth = 480.0;
  static const minBreakpoint = 900.0;
  static const minFeedbackVoteLimit = 1;
  static const maxFeedbackVoteLimit = 10;
  static const defaultFeedbackVoteLimit = 3;
  static const minGroupWindowHours = 1;
  static const maxGroupWindowHours = 48;
  static const defaultGroupWindowHours = 24;
  static const minProfileCooldownHours = 1;
  static const maxProfileCooldownHours = 168;
  static const defaultProfileCooldownHours = 24;
  static const minMilestoneTotalStep = 5;
  static const maxMilestoneTotalStep = 100;
  static const defaultMilestoneTotalStep = 10;
  static const minMilestoneDeptStep = 2;
  static const maxMilestoneDeptStep = 50;
  static const defaultMilestoneDeptStep = 5;

  final bool callingEnabled;
  final bool callingEnabledOnWeb;
  final bool messagingEnabled;
  final bool membersCanPost;
  final double sideColumnWidth;
  final double twoColumnMinWindowWidth;
  final int maxFeedColumns;
  final double threeColumnMinWindowWidth;
  final int feedbackVoteLimit;
  final bool feedActivityEnabled;
  final bool activityNewMember;
  final bool activityPhoto;
  final bool activityPhotoOnUpdate;
  final bool activityProfileUpdated;
  final bool activityMilestones;
  final bool activityNewMemberGrouped;
  final int activityGroupWindowHours;
  final int activityProfileCooldownHours;
  final int activityMilestoneTotalStep;
  final int activityMilestoneDeptStep;

  const AppSettings({
    this.callingEnabled = true,
    this.callingEnabledOnWeb = false,
    this.messagingEnabled = true,
    this.membersCanPost = false,
    this.sideColumnWidth = 320,
    this.twoColumnMinWindowWidth = 1400,
    this.maxFeedColumns = 2,
    this.threeColumnMinWindowWidth = 1800,
    this.feedbackVoteLimit = defaultFeedbackVoteLimit,
    this.feedActivityEnabled = true,
    this.activityNewMember = true,
    this.activityPhoto = true,
    this.activityPhotoOnUpdate = false,
    this.activityProfileUpdated = false,
    this.activityMilestones = false,
    this.activityNewMemberGrouped = false,
    this.activityGroupWindowHours = defaultGroupWindowHours,
    this.activityProfileCooldownHours = defaultProfileCooldownHours,
    this.activityMilestoneTotalStep = defaultMilestoneTotalStep,
    this.activityMilestoneDeptStep = defaultMilestoneDeptStep,
  });

  factory AppSettings.fromMap(Map<String, dynamic>? data) {
    final two = _clampBreakpoint(
      _readDouble(data?['twoColumnMinWindowWidth'], 1400),
    );
    var three = _clampBreakpoint(
      _readDouble(data?['threeColumnMinWindowWidth'], 1800),
    );
    if (three < two) three = two;
    return AppSettings(
      callingEnabled: data?['callingEnabled'] != false,
      callingEnabledOnWeb: data?['callingEnabledOnWeb'] == true,
      messagingEnabled: data?['messagingEnabled'] != false,
      membersCanPost: data?['membersCanPost'] == true,
      sideColumnWidth: _clamp(
        _readDouble(data?['sideColumnWidth'], 320),
        minSideColumnWidth,
        maxSideColumnWidth,
      ),
      twoColumnMinWindowWidth: two,
      maxFeedColumns: _clampInt(_readInt(data?['maxFeedColumns'], 2), 1, 3),
      threeColumnMinWindowWidth: three,
      feedbackVoteLimit: _clampInt(
        _readInt(data?['feedbackVoteLimit'], defaultFeedbackVoteLimit),
        minFeedbackVoteLimit,
        maxFeedbackVoteLimit,
      ),
      feedActivityEnabled: data?['feedActivityEnabled'] != false,
      activityNewMember: data?['activityNewMember'] != false,
      activityPhoto: data?['activityPhoto'] != false,
      activityPhotoOnUpdate: data?['activityPhotoOnUpdate'] == true,
      activityProfileUpdated: data?['activityProfileUpdated'] == true,
      activityMilestones: data?['activityMilestones'] == true,
      activityNewMemberGrouped: data?['activityNewMemberGrouped'] == true,
      activityGroupWindowHours: _clampInt(
        _readInt(data?['activityGroupWindowHours'], defaultGroupWindowHours),
        minGroupWindowHours,
        maxGroupWindowHours,
      ),
      activityProfileCooldownHours: _clampInt(
        _readInt(
          data?['activityProfileCooldownHours'],
          defaultProfileCooldownHours,
        ),
        minProfileCooldownHours,
        maxProfileCooldownHours,
      ),
      activityMilestoneTotalStep: _clampInt(
        _readInt(
          data?['activityMilestoneTotalStep'],
          defaultMilestoneTotalStep,
        ),
        minMilestoneTotalStep,
        maxMilestoneTotalStep,
      ),
      activityMilestoneDeptStep: _clampInt(
        _readInt(data?['activityMilestoneDeptStep'], defaultMilestoneDeptStep),
        minMilestoneDeptStep,
        maxMilestoneDeptStep,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'callingEnabled': callingEnabled,
        'callingEnabledOnWeb': callingEnabledOnWeb,
        'messagingEnabled': messagingEnabled,
        'membersCanPost': membersCanPost,
        'sideColumnWidth': sideColumnWidth,
        'twoColumnMinWindowWidth': twoColumnMinWindowWidth,
        'maxFeedColumns': maxFeedColumns,
        'threeColumnMinWindowWidth': threeColumnMinWindowWidth,
        'feedbackVoteLimit': feedbackVoteLimit,
        'feedActivityEnabled': feedActivityEnabled,
        'activityNewMember': activityNewMember,
        'activityPhoto': activityPhoto,
        'activityPhotoOnUpdate': activityPhotoOnUpdate,
        'activityProfileUpdated': activityProfileUpdated,
        'activityMilestones': activityMilestones,
        'activityNewMemberGrouped': activityNewMemberGrouped,
        'activityGroupWindowHours': activityGroupWindowHours,
        'activityProfileCooldownHours': activityProfileCooldownHours,
        'activityMilestoneTotalStep': activityMilestoneTotalStep,
        'activityMilestoneDeptStep': activityMilestoneDeptStep,
      };

  AppSettings copyWith({
    bool? callingEnabled,
    bool? callingEnabledOnWeb,
    bool? messagingEnabled,
    bool? membersCanPost,
    double? sideColumnWidth,
    double? twoColumnMinWindowWidth,
    int? maxFeedColumns,
    double? threeColumnMinWindowWidth,
    int? feedbackVoteLimit,
    bool? feedActivityEnabled,
    bool? activityNewMember,
    bool? activityPhoto,
    bool? activityPhotoOnUpdate,
    bool? activityProfileUpdated,
    bool? activityMilestones,
    bool? activityNewMemberGrouped,
    int? activityGroupWindowHours,
    int? activityProfileCooldownHours,
    int? activityMilestoneTotalStep,
    int? activityMilestoneDeptStep,
  }) {
    return AppSettings.fromMap({
      'callingEnabled': callingEnabled ?? this.callingEnabled,
      'callingEnabledOnWeb': callingEnabledOnWeb ?? this.callingEnabledOnWeb,
      'messagingEnabled': messagingEnabled ?? this.messagingEnabled,
      'membersCanPost': membersCanPost ?? this.membersCanPost,
      'sideColumnWidth': sideColumnWidth ?? this.sideColumnWidth,
      'twoColumnMinWindowWidth':
          twoColumnMinWindowWidth ?? this.twoColumnMinWindowWidth,
      'maxFeedColumns': maxFeedColumns ?? this.maxFeedColumns,
      'threeColumnMinWindowWidth':
          threeColumnMinWindowWidth ?? this.threeColumnMinWindowWidth,
      'feedbackVoteLimit': feedbackVoteLimit ?? this.feedbackVoteLimit,
      'feedActivityEnabled': feedActivityEnabled ?? this.feedActivityEnabled,
      'activityNewMember': activityNewMember ?? this.activityNewMember,
      'activityPhoto': activityPhoto ?? this.activityPhoto,
      'activityPhotoOnUpdate':
          activityPhotoOnUpdate ?? this.activityPhotoOnUpdate,
      'activityProfileUpdated':
          activityProfileUpdated ?? this.activityProfileUpdated,
      'activityMilestones': activityMilestones ?? this.activityMilestones,
      'activityNewMemberGrouped':
          activityNewMemberGrouped ?? this.activityNewMemberGrouped,
      'activityGroupWindowHours':
          activityGroupWindowHours ?? this.activityGroupWindowHours,
      'activityProfileCooldownHours':
          activityProfileCooldownHours ?? this.activityProfileCooldownHours,
      'activityMilestoneTotalStep':
          activityMilestoneTotalStep ?? this.activityMilestoneTotalStep,
      'activityMilestoneDeptStep':
          activityMilestoneDeptStep ?? this.activityMilestoneDeptStep,
    });
  }

  bool callingEnabledForClient({required bool isWeb}) =>
      isWeb ? callingEnabledOnWeb : callingEnabled;

  bool get callingEnabledAnywhere => callingEnabled || callingEnabledOnWeb;

  CallIncomingAction incomingAction({required bool isWeb}) {
    if (callingEnabledForClient(isWeb: isWeb)) {
      return CallIncomingAction.present;
    }
    if (callingEnabledAnywhere) return CallIncomingAction.ignore;
    return CallIncomingAction.markMissed;
  }

  static double _readDouble(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    return fallback;
  }

  static int _readInt(dynamic value, int fallback) {
    if (value is num) return value.round();
    return fallback;
  }

  static double _clamp(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static int _clampInt(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static double _clampBreakpoint(double value) =>
      _clamp(value, minBreakpoint, 4000);

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.callingEnabled == callingEnabled &&
        other.callingEnabledOnWeb == callingEnabledOnWeb &&
        other.messagingEnabled == messagingEnabled &&
        other.membersCanPost == membersCanPost &&
        other.sideColumnWidth == sideColumnWidth &&
        other.twoColumnMinWindowWidth == twoColumnMinWindowWidth &&
        other.maxFeedColumns == maxFeedColumns &&
        other.threeColumnMinWindowWidth == threeColumnMinWindowWidth &&
        other.feedbackVoteLimit == feedbackVoteLimit &&
        other.feedActivityEnabled == feedActivityEnabled &&
        other.activityNewMember == activityNewMember &&
        other.activityPhoto == activityPhoto &&
        other.activityPhotoOnUpdate == activityPhotoOnUpdate &&
        other.activityProfileUpdated == activityProfileUpdated &&
        other.activityMilestones == activityMilestones &&
        other.activityNewMemberGrouped == activityNewMemberGrouped &&
        other.activityGroupWindowHours == activityGroupWindowHours &&
        other.activityProfileCooldownHours == activityProfileCooldownHours &&
        other.activityMilestoneTotalStep == activityMilestoneTotalStep &&
        other.activityMilestoneDeptStep == activityMilestoneDeptStep;
  }

  @override
  int get hashCode => Object.hash(
        callingEnabled,
        callingEnabledOnWeb,
        messagingEnabled,
        membersCanPost,
        sideColumnWidth,
        twoColumnMinWindowWidth,
        maxFeedColumns,
        threeColumnMinWindowWidth,
        feedbackVoteLimit,
        Object.hash(
          feedActivityEnabled,
          activityNewMember,
          activityPhoto,
          activityPhotoOnUpdate,
          activityProfileUpdated,
          activityMilestones,
          activityNewMemberGrouped,
          activityGroupWindowHours,
          activityProfileCooldownHours,
          activityMilestoneTotalStep,
          activityMilestoneDeptStep,
        ),
      );
}
