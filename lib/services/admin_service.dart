import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;

  // ========== USER MANAGEMENT ==========

  /// Get all users in the system
  Stream<List<UserModel>> getAllUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .toList(),
        );
  }

  Future<void> initializeForUser(String userId) async {
    try {
      // Verify user has admin privileges
      final isAdmin = await isUserAdmin(userId);
      if (!isAdmin) {
        throw Exception('User does not have admin privileges');
      }

      // Initialize any admin-specific services or data
      print('✅ Admin services initialized for user: $userId');

      // You can add additional initialization logic here:
      // - Pre-load admin data
      // - Set up real-time listeners
      // - Initialize analytics
      // - etc.
    } catch (e) {
      print('❌ Failed to initialize admin services: $e');
      rethrow;
    }
  }

  /// Cleanup admin services
  Future<void> cleanup() async {
    // Clean up any resources, listeners, or connections
    print('🔄 Admin services cleaned up');
  }

  /// Suspend/Unsuspend a user
  Future<void> toggleUserSuspension({
    required String userId,
    required bool suspend,
    required String reason,
    required String adminId,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isSuspended': suspend,
        'suspensionReason': suspend ? reason : null,
        'suspendedAt': suspend ? FieldValue.serverTimestamp() : null,
        'suspendedBy': suspend ? adminId : null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Log the action
      await _logAdminAction(
        adminId: adminId,
        action: suspend ? 'user_suspended' : 'user_unsuspended',
        targetUserId: userId,
        description: reason,
      );
    } catch (e) {
      throw Exception('Failed to toggle user suspension: $e');
    }
  }

  /// Delete user account
  Future<void> deleteUser({
    required String userId,
    required String reason,
    required String adminId,
  }) async {
    try {
      // First, delete user's messages
      final messagesSnapshot = await _firestore
          .collectionGroup('messages')
          .where('senderId', isEqualTo: userId)
          .get();

      final batch = _firestore.batch();
      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete user document
      batch.delete(_firestore.collection('users').doc(userId));

      await batch.commit();

      // Log the action
      await _logAdminAction(
        adminId: adminId,
        action: 'user_deleted',
        targetUserId: userId,
        description: reason,
      );
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  // ========== CHAT ROOM MANAGEMENT ==========

  /// Get all chat rooms
  Stream<List<ChatRoom>> getAllChatRooms() {
    return _firestore
        .collection('chatRooms')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => ChatRoom.fromMap(doc.data())).toList(),
        );
  }

  /// Delete a chat room
  Future<void> deleteChatRoom({
    required String chatRoomId,
    required String reason,
    required String adminId,
  }) async {
    try {
      // Delete all messages in the chat room
      final messagesSnapshot = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .get();

      final batch = _firestore.batch();
      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete the chat room
      batch.delete(_firestore.collection('chatRooms').doc(chatRoomId));

      await batch.commit();

      // Log the action
      await _logAdminAction(
        adminId: adminId,
        action: 'chatroom_deleted',
        targetType: 'chatroom',
        targetId: chatRoomId,
        description: reason,
      );
    } catch (e) {
      throw Exception('Failed to delete chat room: $e');
    }
  }

  /// Archive a chat room
  Future<void> archiveChatRoom({
    required String chatRoomId,
    required bool archive,
    required String reason,
    required String adminId,
  }) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'isArchived': archive,
        'archivedAt': archive ? FieldValue.serverTimestamp() : null,
        'archivedBy': archive ? adminId : null,
        'archiveReason': archive ? reason : null,
      });

      // Log the action
      await _logAdminAction(
        adminId: adminId,
        action: archive ? 'chatroom_archived' : 'chatroom_unarchived',
        targetType: 'chatroom',
        targetId: chatRoomId,
        description: reason,
      );
    } catch (e) {
      throw Exception('Failed to archive chat room: $e');
    }
  }

  // ========== MESSAGE MODERATION ==========

  /// Delete a specific message
  Future<void> deleteMessage({
    required String chatRoomId,
    required String messageId,
    required String reason,
    required String adminId,
  }) async {
    try {
      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({
            'isDeleted': true,
            'deletedBy': adminId,
            'deletedAt': FieldValue.serverTimestamp(),
            'deleteReason': reason,
            'originalContent': FieldValue.delete(), // Remove original content
          });

      // Log the action
      await _logAdminAction(
        adminId: adminId,
        action: 'message_deleted',
        targetType: 'message',
        targetId: messageId,
        description: reason,
      );
    } catch (e) {
      throw Exception('Failed to delete message: $e');
    }
  }

  /// Get reported messages
  Stream<List<Map<String, dynamic>>> getReportedMessages() {
    return _firestore
        .collection('reportedMessages')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              ...data,
              'reportDate': (data['reportDate'] as Timestamp).toDate(),
            };
          }).toList(),
        );
  }

  // ========== ANALYTICS & STATISTICS ==========

  /// Get platform statistics
  Future<Map<String, dynamic>> getPlatformStats() async {
    try {
      final usersCount = await _firestore.collection('users').count().get();
      final chatRoomsCount = await _firestore
          .collection('chatRooms')
          .count()
          .get();

      // Get messages count from all chat rooms
      final chatRooms = await _firestore.collection('chatRooms').get();
      int totalMessages = 0;

      for (final room in chatRooms.docs) {
        final messages = await _firestore
            .collection('chatRooms')
            .doc(room.id)
            .collection('messages')
            .count()
            .get();
        totalMessages += messages.count!;
      }

      return {
        'totalUsers': usersCount.count,
        'totalChatRooms': chatRoomsCount.count,
        'totalMessages': totalMessages,
        'activeToday': 0, // You can implement this
        'newThisWeek': 0, // You can implement this
      };
    } catch (e) {
      throw Exception('Failed to get platform stats: $e');
    }
  }

  /// Get user activity logs
  Stream<List<Map<String, dynamic>>> getActivityLogs({int limit = 100}) {
    return _firestore
        .collection('adminLogs')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              ...data,
              'timestamp': (data['timestamp'] as Timestamp).toDate(),
            };
          }).toList(),
        );
  }

  // ========== ADMIN LOGGING ==========

  /// Log admin actions for audit trail
  Future<void> _logAdminAction({
    required String adminId,
    required String action,
    String? targetUserId,
    String? targetType,
    String? targetId,
    required String description,
  }) async {
    try {
      await _firestore.collection('adminLogs').add({
        'adminId': adminId,
        'action': action,
        'targetUserId': targetUserId,
        'targetType': targetType,
        'targetId': targetId,
        'description': description,
        'timestamp': FieldValue.serverTimestamp(),
        'ipAddress': '', // You can get this from request if available
      });
    } catch (e) {
      print('Failed to log admin action: $e');
    }
  }

  /// Check if user has admin privileges
  Future<bool> isUserAdmin(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        return userData['role'] == 'admin' || userData['isAdmin'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // ========== SYSTEM MAINTENANCE ==========

  /// Clean up old messages (data retention)
  Future<void> cleanupOldMessages({required Duration olderThan}) async {
    try {
      final cutoffDate = DateTime.now().subtract(olderThan);

      final chatRooms = await _firestore.collection('chatRooms').get();

      for (final room in chatRooms.docs) {
        final oldMessages = await _firestore
            .collection('chatRooms')
            .doc(room.id)
            .collection('messages')
            .where('timestamp', isLessThan: cutoffDate)
            .get();

        final batch = _firestore.batch();
        for (final doc in oldMessages.docs) {
          batch.delete(doc.reference);
        }

        if (oldMessages.docs.isNotEmpty) {
          await batch.commit();
        }
      }
    } catch (e) {
      throw Exception('Failed to cleanup old messages: $e');
    }
  }

  /// Export chat data for compliance
  Future<String> exportChatData(String chatRoomId) async {
    // This would generate a downloadable report
    // For now, return a placeholder
    return 'Export functionality would be implemented here';
  }
}
