import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/alumni_identity.dart';

enum HomeSectionType { welcome, event, news, text, image }

extension HomeSectionTypeWire on HomeSectionType {
  String get wireName {
    switch (this) {
      case HomeSectionType.welcome:
        return 'welcome';
      case HomeSectionType.event:
        return 'event';
      case HomeSectionType.news:
        return 'news';
      case HomeSectionType.text:
        return 'text';
      case HomeSectionType.image:
        return 'image';
    }
  }

  static HomeSectionType? tryParse(String? value) {
    switch (value) {
      case 'welcome':
        return HomeSectionType.welcome;
      case 'event':
        return HomeSectionType.event;
      case 'news':
        return HomeSectionType.news;
      case 'text':
        return HomeSectionType.text;
      case 'image':
        return HomeSectionType.image;
      default:
        return null;
    }
  }
}

class HomeSection {
  final String id;
  final String wireType;
  final HomeSectionType? type;
  final bool visible;
  final String? headline;
  final String? subtitle;
  final String? title;
  final String? body;
  final String? imageUrl;
  final String? caption;
  final DateTime? date;
  final String? time;
  final String? location;

  const HomeSection({
    required this.id,
    required this.wireType,
    this.type,
    this.visible = true,
    this.headline,
    this.subtitle,
    this.title,
    this.body,
    this.imageUrl,
    this.caption,
    this.date,
    this.time,
    this.location,
  });

  factory HomeSection.typed({
    required String id,
    required HomeSectionType type,
    bool visible = true,
    String? headline,
    String? subtitle,
    String? title,
    String? body,
    String? imageUrl,
    String? caption,
    DateTime? date,
    String? time,
    String? location,
  }) {
    return HomeSection(
      id: id,
      wireType: type.wireName,
      type: type,
      visible: visible,
      headline: headline,
      subtitle: subtitle,
      title: title,
      body: body,
      imageUrl: imageUrl,
      caption: caption,
      date: date,
      time: time,
      location: location,
    );
  }

  factory HomeSection.fallbackWelcome({String id = 'welcome-default'}) {
    return HomeSection.typed(
      id: id,
      type: HomeSectionType.welcome,
      headline: AlumniIdentity.name,
      subtitle: AlumniIdentity.affiliation,
      body: AlumniIdentity.welcomeBody,
    );
  }

  factory HomeSection.fromMap(Map<String, dynamic> data) {
    final wireType = (data['type'] as String?)?.trim() ?? '';
    return HomeSection(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? (data['id'] as String).trim()
          : 'section-${identityHashCode(data)}',
      wireType: wireType.isEmpty ? 'unknown' : wireType,
      type: HomeSectionTypeWire.tryParse(wireType),
      visible: data['visible'] as bool? ?? true,
      headline: _string(data['headline']),
      subtitle: _string(data['subtitle']),
      title: _string(data['title']),
      body: _string(data['body']),
      imageUrl: _string(data['imageUrl']),
      caption: _string(data['caption']),
      date: _timestampToDate(data['date']),
      time: _string(data['time']),
      location: _string(data['location']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': wireType,
      'visible': visible,
      'headline': headline,
      'subtitle': subtitle,
      'title': title,
      'body': body,
      'imageUrl': imageUrl,
      'caption': caption,
      'date': date != null ? Timestamp.fromDate(date!) : null,
      'time': time,
      'location': location,
    }..removeWhere((key, value) => value == null);
  }

  HomeSection copyWith({
    String? id,
    String? wireType,
    HomeSectionType? type,
    bool? visible,
    String? headline,
    String? subtitle,
    String? title,
    String? body,
    String? imageUrl,
    String? caption,
    DateTime? date,
    String? time,
    String? location,
    bool clearDate = false,
  }) {
    final nextType = type ?? this.type;
    final nextWire = wireType ?? (type != null ? type.wireName : this.wireType);
    return HomeSection(
      id: id ?? this.id,
      wireType: nextWire,
      type: nextType,
      visible: visible ?? this.visible,
      headline: headline ?? this.headline,
      subtitle: subtitle ?? this.subtitle,
      title: title ?? this.title,
      body: body ?? this.body,
      imageUrl: imageUrl ?? this.imageUrl,
      caption: caption ?? this.caption,
      date: clearDate ? null : (date ?? this.date),
      time: time ?? this.time,
      location: location ?? this.location,
    );
  }

  static String? _string(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static DateTime? _timestampToDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

class HomePageContent {
  final List<HomeSection> sections;
  final DateTime? updatedAt;
  final String? updatedByUid;

  const HomePageContent({
    required this.sections,
    this.updatedAt,
    this.updatedByUid,
  });

  factory HomePageContent.fallback() {
    return HomePageContent(sections: [HomeSection.fallbackWelcome()]);
  }

  factory HomePageContent.fromMap(Map<String, dynamic>? data) {
    if (data == null) {
      return HomePageContent.fallback();
    }
    final raw = data['sections'];
    final sections = <HomeSection>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          sections.add(HomeSection.fromMap(item));
        } else if (item is Map) {
          sections.add(HomeSection.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }
    return HomePageContent(
      sections: sections,
      updatedAt: HomeSection._timestampToDate(data['updatedAt']),
      updatedByUid: HomeSection._string(data['updatedByUid']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sections': sections.map((section) => section.toMap()).toList(),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'updatedByUid': updatedByUid,
    }..removeWhere((key, value) => value == null);
  }

  List<HomeSection> get visibleSections =>
      sections.where((section) => section.visible && section.type != null).toList();

  List<HomeSection> get forDisplay {
    final visible = visibleSections;
    if (visible.isEmpty) {
      return [HomeSection.fallbackWelcome()];
    }
    return visible;
  }

  HomePageContent copyWithSections(List<HomeSection> next) {
    return HomePageContent(
      sections: next,
      updatedAt: updatedAt,
      updatedByUid: updatedByUid,
    );
  }

  HomePageContent insertSection(int index, HomeSection section) {
    final next = [...sections];
    final clamped = index.clamp(0, next.length);
    next.insert(clamped, section);
    return copyWithSections(next);
  }

  HomePageContent removeSectionAt(int index) {
    if (index < 0 || index >= sections.length) {
      return this;
    }
    final next = [...sections]..removeAt(index);
    return copyWithSections(next);
  }

  HomePageContent moveSection(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= sections.length ||
        newIndex < 0 ||
        newIndex >= sections.length ||
        oldIndex == newIndex) {
      return this;
    }
    final next = [...sections];
    final item = next.removeAt(oldIndex);
    next.insert(newIndex, item);
    return copyWithSections(next);
  }

  HomePageContent replaceSection(int index, HomeSection section) {
    if (index < 0 || index >= sections.length) {
      return this;
    }
    final next = [...sections];
    next[index] = section;
    return copyWithSections(next);
  }

  static HomeSection blankSection(HomeSectionType type) {
    return HomeSection.typed(
      id: 'section-${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      headline: type == HomeSectionType.welcome ? AlumniIdentity.name : null,
      subtitle:
          type == HomeSectionType.welcome ? AlumniIdentity.affiliation : null,
      body: type == HomeSectionType.welcome ? AlumniIdentity.welcomeBody : null,
    );
  }
}

String formatHomeDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
