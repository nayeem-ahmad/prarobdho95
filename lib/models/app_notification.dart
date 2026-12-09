import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum for notification types
enum NotificationType {
  announcement('announcement'),
  event('event'),
  gallery('gallery'),
  member('member'),
  system('system');

  final String value;
  const NotificationType(this.value);

  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => NotificationType.announcement,
    );
  }
}

/// Enum for target types
enum NotificationTargetType {
  all('all'),
  group('group'),
  individual('individual');

  final String value;
  const NotificationTargetType(this.value);

  static NotificationTargetType fromString(String value) {
    return NotificationTargetType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => NotificationTargetType.all,
    );
  }
}

/// Main notification model (stored in global notifications collection)
class AppNotification {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  
  // Targeting
  final NotificationTargetType targetType;
  final List<String> targetGroups; // if targetType is group
  final List<String> targetUserIds; // if targetType is individual
  
  // Metadata
  final String createdByUid;
  final String createdByName;
  final DateTime createdAt;
  
  // Actions
  final String? actionType; // 'open_event', 'open_gallery', 'open_profile', 'none'
  final Map<String, dynamic>? actionData; // { eventId: 'xyz', galleryId: 'abc' }
  
  // Status tracking
  final List<String> readBy; // array of users who read it
  final int totalRecipients;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.targetType,
    this.targetGroups = const [],
    this.targetUserIds = const [],
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    this.actionType,
    this.actionData,
    this.readBy = const [],
    this.totalRecipients = 0,
  });

  // Convert from Firestore document
  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: NotificationType.fromString(data['type'] ?? 'announcement'),
      targetType: NotificationTargetType.fromString(data['targetType'] ?? 'all'),
      targetGroups: List<String>.from(data['targetGroups'] ?? []),
      targetUserIds: List<String>.from(data['targetUserIds'] ?? []),
      createdByUid: data['createdByUid'] ?? '',
      createdByName: data['createdByName'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      actionType: data['actionType'],
      actionData: data['actionData'] != null 
          ? Map<String, dynamic>.from(data['actionData']) 
          : null,
      readBy: List<String>.from(data['readBy'] ?? []),
      totalRecipients: data['totalRecipients'] ?? 0,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'body': body,
      'type': type.value,
      'targetType': targetType.value,
      'targetGroups': targetGroups,
      'targetUserIds': targetUserIds,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': Timestamp.fromDate(createdAt),
      'actionType': actionType,
      'actionData': actionData,
      'readBy': readBy,
      'totalRecipients': totalRecipients,
    };
  }

  // Copy with method for updates
  AppNotification copyWith({
    String? id,
    String? title,
    String? body,
    NotificationType? type,
    NotificationTargetType? targetType,
    List<String>? targetGroups,
    List<String>? targetUserIds,
    String? createdByUid,
    String? createdByName,
    DateTime? createdAt,
    String? actionType,
    Map<String, dynamic>? actionData,
    List<String>? readBy,
    int? totalRecipients,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      targetType: targetType ?? this.targetType,
      targetGroups: targetGroups ?? this.targetGroups,
      targetUserIds: targetUserIds ?? this.targetUserIds,
      createdByUid: createdByUid ?? this.createdByUid,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      actionType: actionType ?? this.actionType,
      actionData: actionData ?? this.actionData,
      readBy: readBy ?? this.readBy,
      totalRecipients: totalRecipients ?? this.totalRecipients,
    );
  }
}
