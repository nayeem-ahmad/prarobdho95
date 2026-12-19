import 'package:cloud_firestore/cloud_firestore.dart';

class Gallery {
  final String id;
  final String title;
  final String description;
  final DateTime occasionDate;
  final String? coverImageUrl;
  final String createdByUid;
  final String createdByName;
  final DateTime createdAt;
  final bool isPublished;
  final bool allowContributions;
  final int contributorsCount;
  final int mediaCount;
  final List<String> tags;

  Gallery({
    required this.id,
    required this.title,
    required this.description,
    required this.occasionDate,
    this.coverImageUrl,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.isPublished,
    this.allowContributions = true,
    this.contributorsCount = 0,
    this.mediaCount = 0,
    this.tags = const [],
  });

  static DateTime _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  factory Gallery.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? {};
    return Gallery(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      occasionDate: _readDate(map['occasionDate']),
      coverImageUrl: map['coverImageUrl'],
      createdByUid: map['createdByUid'] ?? '',
      createdByName: map['createdByName'] ?? '',
      createdAt: _readDate(map['createdAt']),
      isPublished: map['isPublished'] ?? false,
      allowContributions: map['allowContributions'] != false,
      contributorsCount: map['contributorsCount'] ?? 0,
      mediaCount: map['mediaCount'] ?? 0,
      tags: List<String>.from(map['tags'] ?? []),
    );
  }

  factory Gallery.fromFirestore(DocumentSnapshot doc) {
    return Gallery.fromMap(doc.id, doc.data() as Map<String, dynamic>?);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'occasionDate': Timestamp.fromDate(occasionDate),
      'coverImageUrl': coverImageUrl,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': Timestamp.fromDate(createdAt),
      'isPublished': isPublished,
      'allowContributions': allowContributions,
      'contributorsCount': contributorsCount,
      'mediaCount': mediaCount,
      'tags': tags,
    };
  }

  bool canUpload({required bool isAdmin}) =>
      isPublished && (isAdmin || allowContributions);

  Gallery copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? occasionDate,
    String? coverImageUrl,
    String? createdByUid,
    String? createdByName,
    DateTime? createdAt,
    bool? isPublished,
    bool? allowContributions,
    int? contributorsCount,
    int? mediaCount,
    List<String>? tags,
  }) {
    return Gallery(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      occasionDate: occasionDate ?? this.occasionDate,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      createdByUid: createdByUid ?? this.createdByUid,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      isPublished: isPublished ?? this.isPublished,
      allowContributions: allowContributions ?? this.allowContributions,
      contributorsCount: contributorsCount ?? this.contributorsCount,
      mediaCount: mediaCount ?? this.mediaCount,
      tags: tags ?? this.tags,
    );
  }
}
