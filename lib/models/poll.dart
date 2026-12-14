import 'package:cloud_firestore/cloud_firestore.dart';

class PollOption {
  final String id;
  final String text;
  final String createdByUid;
  final List<String> voterUids;

  const PollOption({
    required this.id,
    required this.text,
    required this.createdByUid,
    this.voterUids = const [],
  });

  factory PollOption.fromMap(Map<String, dynamic> map) {
    return PollOption(
      id: map['id'] as String? ?? '',
      text: map['text'] as String? ?? '',
      createdByUid: map['createdByUid'] as String? ?? '',
      voterUids: List<String>.from(map['voterUids'] ?? const []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'createdByUid': createdByUid,
      'voterUids': voterUids,
    };
  }

  PollOption copyWith({List<String>? voterUids}) {
    return PollOption(
      id: id,
      text: text,
      createdByUid: createdByUid,
      voterUids: voterUids ?? this.voterUids,
    );
  }
}

class Poll {
  static const int minOptions = 2;
  static const int maxOptions = 10;

  final bool allowMultiple;
  final bool allowAddOptions;
  final bool closed;
  final DateTime? closesAt;
  final List<PollOption> options;

  const Poll({
    this.allowMultiple = false,
    this.allowAddOptions = false,
    this.closed = false,
    this.closesAt,
    required this.options,
  });

  static String newOptionId() =>
      'o${DateTime.now().microsecondsSinceEpoch}';

  /// Null when [map] is missing or has no options.
  static Poll? fromMap(Map<String, dynamic>? map) {
    if (map == null) return null;
    final raw = map['options'];
    if (raw is! List || raw.isEmpty) return null;
    return Poll(
      allowMultiple: map['allowMultiple'] == true,
      allowAddOptions: map['allowAddOptions'] == true,
      closed: map['closed'] == true,
      closesAt: _date(map['closesAt']),
      options: raw
          .whereType<Map>()
          .map((item) => PollOption.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'allowMultiple': allowMultiple,
      'allowAddOptions': allowAddOptions,
      'closed': closed,
      'closesAt': closesAt == null ? null : Timestamp.fromDate(closesAt!),
      'options': options.map((option) => option.toMap()).toList(),
    };
  }

  bool isClosed([DateTime? now]) {
    if (closed) return true;
    if (closesAt == null) return false;
    return !closesAt!.isAfter(now ?? DateTime.now());
  }

  int get voteCount =>
      options.fold(0, (total, option) => total + option.voterUids.length);

  int get voterCount {
    final ids = <String>{};
    for (final option in options) {
      ids.addAll(option.voterUids);
    }
    return ids.length;
  }

  bool hasVoted(String uid) =>
      options.any((option) => option.voterUids.contains(uid));

  Set<String> selectedOptionIds(String uid) => options
      .where((option) => option.voterUids.contains(uid))
      .map((option) => option.id)
      .toSet();

  PollOption? optionById(String id) {
    for (final option in options) {
      if (option.id == id) return option;
    }
    return null;
  }

  double shareOf(String optionId) {
    if (voteCount == 0) return 0;
    final option = optionById(optionId);
    if (option == null) return 0;
    return option.voterUids.length / voteCount;
  }

  Poll vote({required String uid, required String optionId, DateTime? now}) {
    if (isClosed(now)) {
      throw StateError('Poll is closed');
    }
    if (optionById(optionId) == null) {
      throw ArgumentError('Unknown option');
    }
    final selected = selectedOptionIds(uid);
    if (allowMultiple) {
      if (selected.contains(optionId)) {
        return _withoutVote(uid, optionId);
      }
      return _withVote(uid, optionId);
    }
    if (selected.contains(optionId)) {
      return _withoutVote(uid, optionId);
    }
    var next = this;
    for (final id in selected) {
      next = next._withoutVote(uid, id);
    }
    return next._withVote(uid, optionId);
  }

  Poll addOption({
    required String uid,
    required String text,
    required String id,
    DateTime? now,
    bool authorOverride = false,
  }) {
    if (isClosed(now)) {
      throw StateError('Poll is closed');
    }
    if (!allowAddOptions && !authorOverride) {
      throw StateError('Adding options is not allowed');
    }
    if (options.length >= maxOptions) {
      throw StateError('At most 10 options');
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Option text is empty');
    }
    final duplicate = options.any(
      (option) => option.text.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Duplicate option');
    }
    return copyWith(
      options: [
        ...options,
        PollOption(id: id, text: trimmed, createdByUid: uid),
      ],
    );
  }

  Poll close() => copyWith(closed: true);

  static String? validateForCreate(List<String> texts) {
    final filled = texts.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();
    if (filled.length < minOptions) return 'Add at least 2 options';
    if (filled.length > maxOptions) return 'At most 10 options';
    final seen = <String>{};
    for (final text in filled) {
      final key = text.toLowerCase();
      if (!seen.add(key)) return 'Options must be unique';
    }
    return null;
  }

  Poll copyWith({
    bool? allowMultiple,
    bool? allowAddOptions,
    bool? closed,
    DateTime? closesAt,
    List<PollOption>? options,
    bool clearClosesAt = false,
  }) {
    return Poll(
      allowMultiple: allowMultiple ?? this.allowMultiple,
      allowAddOptions: allowAddOptions ?? this.allowAddOptions,
      closed: closed ?? this.closed,
      closesAt: clearClosesAt ? null : (closesAt ?? this.closesAt),
      options: options ?? this.options,
    );
  }

  Poll _withVote(String uid, String optionId) {
    return copyWith(
      options: options
          .map(
            (option) => option.id == optionId
                ? option.copyWith(voterUids: [...option.voterUids, uid])
                : option,
          )
          .toList(),
    );
  }

  Poll _withoutVote(String uid, String optionId) {
    return copyWith(
      options: options
          .map(
            (option) => option.id == optionId
                ? option.copyWith(
                    voterUids: option.voterUids.where((id) => id != uid).toList(),
                  )
                : option,
          )
          .toList(),
    );
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    return null;
  }
}
