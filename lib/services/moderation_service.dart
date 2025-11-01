import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/moderation_model.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import 'package:uuid/uuid.dart';
import '../repositories/chat_room_repository.dart';
import '../repositories/user_repository.dart';

class ModerationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserRepository _userRepository = UserRepository();
  final ChatRoomRepository _chatRoomRepository = ChatRoomRepository();

  // Check if user can perform action in channel
  Future<bool> canUserPerformAction({
    required String chatRoomId,
    required String userId,
    required String action,
  }) async {
    final chatRoomDoc = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .get();

    if (!chatRoomDoc.exists) return false;

    final chatRoom = ChatRoom.fromMap(chatRoomDoc.data()!);

    // Check user role and permissions
    if (chatRoom.adminId == userId) return true;
    if (chatRoom.managers?.contains(userId) ?? false) return true;

    // Check specific permissions from settings
    final permissions = chatRoom.permissions ?? {};
    return permissions[action] ?? false;
  }

  Future<String> _getUserName(String userId) async {
    // Lookup the username by userId from your user data store or cache
    // Example:
    final user = await _userRepository.getUserById(userId);
    return user?.name ?? 'Unknown User';
  }

  Future<String> _getChatRoomName(String chatRoomId) async {
    // Lookup the chat room name by chatRoomId from your data source
    final chatRoom = await _chatRoomRepository.getChatRoomById(chatRoomId);
    return chatRoom?.name ?? 'Unknown ChatRoom';
  }

  // Process mentions in message
  Future<List<MentionNotification>> processMentions({
    required Message message,
    required String chatRoomId,
  }) async {
    final mentions = message.mentions;
    final notifications = <MentionNotification>[];

    for (final mentionedUserId in mentions) {
      final mentionedByUserName = await _getUserName(message.senderId);
      final chatRoomName = await _getChatRoomName(chatRoomId);

      final notification = MentionNotification(
        id: const Uuid().v4(), // Generate a unique ID
        messageId: message.id,
        chatRoomId: chatRoomId,
        mentionedUserId: mentionedUserId,
        mentionedByUserId: message.senderId,
        mentionedByUserName: mentionedByUserName,
        messagePreview: message.content.length > 50
            ? '${message.content.substring(0, 50)}...'
            : message.content,
        timestamp: DateTime.now(),
        isRead: false,
        chatRoomName: chatRoomName,
        type: MentionType.direct, // Choose appropriate type
      );

      // Store notification
      await _firestore
          .collection('mentionNotifications')
          .doc(mentionedUserId)
          .collection('mentions')
          .doc(message.id)
          .set(notification.toMap());

      notifications.add(notification);
    }

    return notifications;
  }

  // Validate message content against moderation rules
  Future<bool> validateMessage({
    required String content,
    required String chatRoomId,
  }) async {
    final chatRoomDoc = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .get();

    if (!chatRoomDoc.exists) return true;

    final chatRoom = ChatRoom.fromMap(chatRoomDoc.data()!);
    final moderation = chatRoom.settings?['moderation'] ?? {};
    final blockedWords = List<String>.from(moderation['blockedWords'] ?? []);

    // Check for blocked words
    for (final word in blockedWords) {
      if (content.toLowerCase().contains(word.toLowerCase())) {
        return false;
      }
    }

    return true;
  }

  // Get user's unread mentions
  Stream<List<MentionNotification>> getUserMentions(String userId) {
    return _firestore
        .collection('mentionNotifications')
        .doc(userId)
        .collection('mentions')
        .where('isRead', isEqualTo: false)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MentionNotification.fromMap(doc.data()))
              .toList(),
        );
  }

  // Mark mention as read
  Future<void> markMentionAsRead({
    required String userId,
    required String messageId,
  }) async {
    await _firestore
        .collection('mentionNotifications')
        .doc(userId)
        .collection('mentions')
        .doc(messageId)
        .update({'isRead': true});
  }
}
