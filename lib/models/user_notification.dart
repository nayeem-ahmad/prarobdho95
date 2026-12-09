import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_notification.dart';

/// User-specific notification model (stored in user's subcollection)
class UserNotification {
  final String id; // same as main notification id
  final String title;
  final String body;
  final NotificationType type;
  final bool isRead;
  final DateTime receivedAt;
  final DateTime? readAt;
  final String? actionType;
  final Map<String, dynamic>? actionData;

  UserNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.isRead = false,
    required this.receivedAt,
    this.readAt,
    this.actionType,
    this.actionData,
  });

  // Convert from Firestore document
  factory UserNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserNotification(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: NotificationType.fromString(data['type'] ?? 'announcement'),
      isRead: data['isRead'] ?? false,
      receivedAt: (data['receivedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      actionType: data['actionType'],
      actionData: data['actionData'] != null 
          ? Map<String, dynamic>.from(data['actionData']) 
          : null,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'body': body,
      'type': type.value,
      'isRead': isRead,
      'receivedAt': Timestamp.fromDate(receivedAt),
      'readAt': readAt != null ? Timestamp.fromDate(readAt!) : null,
      'actionType': actionType,
      'actionData': actionData,
    };
  }

  // Copy with method for updates
  UserNotification copyWith({
    String? id,
    String? title,
    String? body,
    NotificationType? type,
    bool? isRead,
    DateTime? receivedAt,
    DateTime? readAt,
    String? actionType,
    Map<String, dynamic>? actionData,
  }) {
    return UserNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      receivedAt: receivedAt ?? this.receivedAt,
      readAt: readAt ?? this.readAt,
      actionType: actionType ?? this.actionType,
      actionData: actionData ?? this.actionData,
    );
  }

  // Helper method to get time ago text
  String getTimeAgo() {
    final difference = DateTime.now().difference(receivedAt);
    
    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }
}
