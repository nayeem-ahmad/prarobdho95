import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_notification.dart';
import '../models/user_notification.dart';
import '../services/firebase_service.dart';

class NotificationService {
  static final FirebaseFirestore _firestore = FirebaseService.firestore;

  // Collection references
  static CollectionReference get _notificationsCollection =>
      _firestore.collection('notifications');

  static CollectionReference _userNotificationsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('notifications');

  /// Create and send a notification to target users
  static Future<String> sendNotification({
    required String title,
    required String body,
    required NotificationType type,
    required NotificationTargetType targetType,
    List<String> targetGroups = const [],
    List<String> targetUserIds = const [],
    required String createdByUid,
    required String createdByName,
    String? actionType,
    Map<String, dynamic>? actionData,
  }) async {
    try {
      print('=== Starting notification send ===');
      print('Target type: $targetType');
      
      // Get target user IDs based on target type
      List<String> recipientIds = [];
      
      if (targetType == NotificationTargetType.all) {
        print('Fetching all users...');
        // Get all users
        final usersSnapshot = await _firestore.collection('users').get();
        recipientIds = usersSnapshot.docs.map((doc) => doc.id).toList();
        print('Found ${recipientIds.length} users');
      } else if (targetType == NotificationTargetType.group) {
        print('Fetching users for groups: $targetGroups');
        // Get users in specified groups
        for (String group in targetGroups) {
          final groupUsersSnapshot = await _firestore
              .collection('users')
              .where('group', isEqualTo: group)
              .get();
          recipientIds.addAll(groupUsersSnapshot.docs.map((doc) => doc.id));
          print('Group $group has ${groupUsersSnapshot.docs.length} users');
        }
      } else if (targetType == NotificationTargetType.individual) {
        recipientIds = targetUserIds;
        print('Sending to ${recipientIds.length} specific users');
      }

      // Remove duplicates
      recipientIds = recipientIds.toSet().toList();
      print('Total unique recipients: ${recipientIds.length}');

      if (recipientIds.isEmpty) {
        throw Exception('No recipients found for the selected target');
      }

      // Create main notification document
      print('Creating main notification document...');
      final notificationData = AppNotification(
        id: '', // Will be set by Firestore
        title: title,
        body: body,
        type: type,
        targetType: targetType,
        targetGroups: targetGroups,
        targetUserIds: targetUserIds,
        createdByUid: createdByUid,
        createdByName: createdByName,
        createdAt: DateTime.now(),
        actionType: actionType,
        actionData: actionData,
        readBy: [],
        totalRecipients: recipientIds.length,
      );

      final notificationRef = await _notificationsCollection.add(
        notificationData.toFirestore(),
      );
      print('Main notification created with ID: ${notificationRef.id}');

      // Create user-specific notification copies
      print('Creating user notification copies in batch...');
      final batch = _firestore.batch();
      final now = DateTime.now();

      for (String userId in recipientIds) {
        final userNotificationData = UserNotification(
          id: notificationRef.id,
          title: title,
          body: body,
          type: type,
          isRead: false,
          receivedAt: now,
          actionType: actionType,
          actionData: actionData,
        );

        final userNotificationRef = _userNotificationsCollection(userId)
            .doc(notificationRef.id);
        
        batch.set(userNotificationRef, userNotificationData.toFirestore());
      }

      // Commit batch
      print('Committing batch write for ${recipientIds.length} users...');
      await batch.commit();

      print('✓ Notification sent successfully to ${recipientIds.length} users');
      return notificationRef.id;
    } catch (e, stackTrace) {
      print('✗ Error sending notification: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get user's notifications stream
  static Stream<List<UserNotification>> getUserNotificationsStream(
    String userId,
  ) {
    return _userNotificationsCollection(userId)
        .orderBy('receivedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserNotification.fromFirestore(doc))
          .toList();
    });
  }

  /// Get unread notifications count
  static Stream<int> getUnreadCountStream(String userId) {
    return _userNotificationsCollection(userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Mark notification as read for a user
  static Future<void> markAsRead(String userId, String notificationId) async {
    try {
      // Update user's notification
      await _userNotificationsCollection(userId)
          .doc(notificationId)
          .update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });

      // Update main notification's readBy array
      await _notificationsCollection.doc(notificationId).update({
        'readBy': FieldValue.arrayUnion([userId]),
      });
    } catch (e) {
      print('Error marking notification as read: $e');
      rethrow;
    }
  }

  /// Mark all notifications as read for a user
  static Future<void> markAllAsRead(String userId) async {
    try {
      final unreadSnapshot = await _userNotificationsCollection(userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();

      for (var doc in unreadSnapshot.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });

        // Update main notification
        batch.update(_notificationsCollection.doc(doc.id), {
          'readBy': FieldValue.arrayUnion([userId]),
        });
      }

      await batch.commit();
    } catch (e) {
      print('Error marking all notifications as read: $e');
      rethrow;
    }
  }

  /// Delete a notification for a user (only from their subcollection)
  static Future<void> deleteUserNotification(
    String userId,
    String notificationId,
  ) async {
    try {
      await _userNotificationsCollection(userId)
          .doc(notificationId)
          .delete();
    } catch (e) {
      print('Error deleting notification: $e');
      rethrow;
    }
  }

  /// Delete all notifications for a user
  static Future<void> deleteAllUserNotifications(String userId) async {
    try {
      final snapshot = await _userNotificationsCollection(userId).get();
      final batch = _firestore.batch();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      print('Error deleting all notifications: $e');
      rethrow;
    }
  }

  /// Get sent notifications by admin (for admin view)
  static Stream<List<AppNotification>> getSentNotificationsStream(
    String adminUid,
  ) {
    return _notificationsCollection
        .where('createdByUid', isEqualTo: adminUid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AppNotification.fromFirestore(doc))
          .toList();
    });
  }

  /// Get all sent notifications (for super admin view)
  static Stream<List<AppNotification>> getAllSentNotificationsStream() {
    return _notificationsCollection
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AppNotification.fromFirestore(doc))
          .toList();
    });
  }

  /// Get notification statistics
  static Future<Map<String, dynamic>> getNotificationStats(
    String notificationId,
  ) async {
    try {
      final notificationDoc = await _notificationsCollection
          .doc(notificationId)
          .get();
      
      if (!notificationDoc.exists) {
        return {};
      }

      final notification = AppNotification.fromFirestore(notificationDoc);
      
      return {
        'totalRecipients': notification.totalRecipients,
        'readCount': notification.readBy.length,
        'unreadCount': notification.totalRecipients - notification.readBy.length,
        'readPercentage': notification.totalRecipients > 0
            ? (notification.readBy.length / notification.totalRecipients * 100)
                .toStringAsFixed(1)
            : '0.0',
      };
    } catch (e) {
      print('Error getting notification stats: $e');
      return {};
    }
  }
}
