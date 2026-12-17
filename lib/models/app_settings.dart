class AppSettings {
  static const defaults = AppSettings();

  static const minSideColumnWidth = 240.0;
  static const maxSideColumnWidth = 480.0;
  static const minBreakpoint = 900.0;
  static const minFeedbackVoteLimit = 1;
  static const maxFeedbackVoteLimit = 10;
  static const defaultFeedbackVoteLimit = 3;

  final bool callingEnabled;
  final bool messagingEnabled;
  final bool membersCanPost;
  final double sideColumnWidth;
  final double twoColumnMinWindowWidth;
  final int maxFeedColumns;
  final double threeColumnMinWindowWidth;
  final int feedbackVoteLimit;

  const AppSettings({
    this.callingEnabled = true,
    this.messagingEnabled = true,
    this.membersCanPost = false,
    this.sideColumnWidth = 320,
    this.twoColumnMinWindowWidth = 1400,
    this.maxFeedColumns = 2,
    this.threeColumnMinWindowWidth = 1800,
    this.feedbackVoteLimit = defaultFeedbackVoteLimit,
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
    );
  }

  Map<String, dynamic> toMap() => {
        'callingEnabled': callingEnabled,
        'messagingEnabled': messagingEnabled,
        'membersCanPost': membersCanPost,
        'sideColumnWidth': sideColumnWidth,
        'twoColumnMinWindowWidth': twoColumnMinWindowWidth,
        'maxFeedColumns': maxFeedColumns,
        'threeColumnMinWindowWidth': threeColumnMinWindowWidth,
        'feedbackVoteLimit': feedbackVoteLimit,
      };

  AppSettings copyWith({
    bool? callingEnabled,
    bool? messagingEnabled,
    bool? membersCanPost,
    double? sideColumnWidth,
    double? twoColumnMinWindowWidth,
    int? maxFeedColumns,
    double? threeColumnMinWindowWidth,
    int? feedbackVoteLimit,
  }) {
    return AppSettings.fromMap({
      'callingEnabled': callingEnabled ?? this.callingEnabled,
      'messagingEnabled': messagingEnabled ?? this.messagingEnabled,
      'membersCanPost': membersCanPost ?? this.membersCanPost,
      'sideColumnWidth': sideColumnWidth ?? this.sideColumnWidth,
      'twoColumnMinWindowWidth':
          twoColumnMinWindowWidth ?? this.twoColumnMinWindowWidth,
      'maxFeedColumns': maxFeedColumns ?? this.maxFeedColumns,
      'threeColumnMinWindowWidth':
          threeColumnMinWindowWidth ?? this.threeColumnMinWindowWidth,
      'feedbackVoteLimit': feedbackVoteLimit ?? this.feedbackVoteLimit,
    });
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
        other.messagingEnabled == messagingEnabled &&
        other.membersCanPost == membersCanPost &&
        other.sideColumnWidth == sideColumnWidth &&
        other.twoColumnMinWindowWidth == twoColumnMinWindowWidth &&
        other.maxFeedColumns == maxFeedColumns &&
        other.threeColumnMinWindowWidth == threeColumnMinWindowWidth &&
        other.feedbackVoteLimit == feedbackVoteLimit;
  }

  @override
  int get hashCode => Object.hash(
        callingEnabled,
        messagingEnabled,
        membersCanPost,
        sideColumnWidth,
        twoColumnMinWindowWidth,
        maxFeedColumns,
        threeColumnMinWindowWidth,
        feedbackVoteLimit,
      );
}
