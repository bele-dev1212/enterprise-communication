import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';

import '../models/message_model.dart';
import '../models/chat_room_model.dart';
import 'connectivity_service.dart';
import '../utils/offline_queue_manager.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = Uuid();
  final ConnectivityService _connectivityService = ConnectivityService();
  final offlineQueueManager = OfflineQueueManager.instance;

  // ========== INITIALIZATION & OFFLINE SYNC ==========

  /// Initialize chat service with offline capabilities
  void initialize() {
    print('🚀 Initializing ChatService with offline support...');
    _initializeOfflineSync();

    // Sync any existing offline messages on startup
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await syncOfflineMessages();
    });
  }

  void _initializeOfflineSync() {
    // Listen for connectivity changes and sync when back online
    _connectivityService.connectionStream.listen((isConnected) {
      if (isConnected) {
        print('🌐 Connection restored - syncing offline messages');
        syncOfflineMessages();
      } else {
        print('📶 Connection lost - messages will be queued offline');
      }
    });
  }

  // ========== ENHANCED MESSAGE SENDING WITH OFFLINE SUPPORT ==========

  /// Enhanced sendMessage with offline support - MAIN METHOD
  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required MessageType type,
    required String content,
    String? fileUrl,
    String? replyTo,
    String? senderName,
    required List<String> mentions,
    required String recipientId, // Added for offline queue
  }) async {
    try {
      print('🚀 STARTING MESSAGE SEND PROCESS for room: $chatRoomId');

      // Check connectivity first
      final isConnected = await _connectivityService.checkConnection();

      if (!isConnected) {
        print('📶 Device is offline - saving message to offline queue');

        // Create offline message
        final offlineMessage = {
          'id': _uuid.v4(),
          'chatRoomId': chatRoomId,
          'senderId': senderId,
          'senderName': senderName ?? 'User',
          'type': type.name,
          'content': content,
          'fileUrl': fileUrl,
          'replyTo': replyTo,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isOffline': true,
          'pendingSync': true,
          'createdAt': DateTime.now().toIso8601String(),
        };

        await offlineQueueManager.addToQueue();
        print('💾 Message saved to offline queue: $content');
        return; // Exit early - message will be synced when online
      }

      // ========== ONLINE MESSAGE SENDING (YOUR EXISTING CODE) ==========

      // 1. ENSURE CHAT ROOM EXISTS FIRST - WITH PROPER ERROR HANDLING
      final userIds = chatRoomId.replaceFirst('direct_', '').split('_');
      if (userIds.length >= 2) {
        try {
          await ensureChatRoomExists(userIds[0], userIds[1]);
          print('✅ Chat room ensured to exist');
        } catch (e) {
          print('❌ Chat room creation failed: $e');
          throw Exception('Failed to create or verify chat room: $e');
        }
      }

      // 2. CHECK IF CHAT ROOM EXISTS WITH RETRY
      DocumentSnapshot chatRoomDoc;
      try {
        chatRoomDoc = await _firestore
            .collection('chatRooms')
            .doc(chatRoomId)
            .get();
      } catch (e) {
        print('❌ Firestore read error: $e');
        throw Exception('Network error: Failed to access chat room');
      }

      if (!chatRoomDoc.exists) {
        print('❌ Chat room document does not exist: $chatRoomId');
        throw Exception(
          'Chat room "$chatRoomId" not found. Cannot send message.',
        );
      }

      // 3. GET CHAT ROOM DATA - PROPERLY TYPED
      final chatRoomData = chatRoomDoc.data() as Map<String, dynamic>?;
      if (chatRoomData == null) {
        throw Exception('Chat room data is null');
      }

      print('📋 Chat room data retrieved: ${chatRoomData['name']}');

      // 4. VERIFY USER IS PARTICIPANT - FIXED
      final participantsDynamic = chatRoomData['participants'];
      final participants = (participantsDynamic is List)
          ? participantsDynamic.map((item) => item.toString()).toList()
          : [];

      print('👥 Participants: $participants');

      if (participants.isEmpty) {
        throw Exception('Chat room has no participants');
      }

      if (!participants.contains(senderId)) {
        throw Exception('You are not a member of this chat room');
      }

      // 5. CREATE MESSAGE WITH ALL REQUIRED FIELDS FOR Message.fromMap()
      final messageId = _uuid.v4();
      final clientTimestamp = DateTime.now();

      // ✅ FIX: ADD ALL REQUIRED FIELDS FOR YOUR MESSAGE MODEL
      final message = {
        'id': messageId,
        'chatRoomId': chatRoomId,
        'senderId': senderId,
        'senderName': senderName ?? 'User',
        'content': content,
        'timestamp': clientTimestamp.millisecondsSinceEpoch,
        'type': type.name,
        'fileUrl': fileUrl,
        'deliveryStatus': 'MessageDeliveryStatus.sending',
        'deliveredTo': [],
        'readReceipts': {},
        'isRead': false,
        'replyTo': replyTo,
        'replyCount': 0,
        'readBy': [senderId],
        'isDelivered': true,
        'reactions': [],
        'mentions': [],
        'isEdited': false,
        'chatId': chatRoomId,
        'fileStatus': 'none',
        'isEncrypted': false,
        'isExpired': false,
        'isSelfDestructing': false,
        'isRecalled': false,
        'screenshotDetected': false,
        'securityMetadata': {},
      };

      print('📝 Attempting to send message: $content');

      // 6. SEND MESSAGE WITH BATCH OPERATION (ATOMIC)
      final batch = _firestore.batch();

      // Add message to messages collection
      final messageRef = _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId);
      batch.set(messageRef, message);

      // UPDATE CHAT ROOM LAST MESSAGE
      final chatRoomRef = _firestore.collection('chatRooms').doc(chatRoomId);
      batch.update(chatRoomRef, {
        'lastMessage': content,
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'lastMessageSenderId': senderId,
        'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
      });

      // Commit both operations atomically
      await batch.commit();

      print('✅ MESSAGE SENT SUCCESSFULLY to room: $chatRoomId');
      print('   Message ID: $messageId');
      print('   Content: $content');

      // ✅ ADDED: SEND NOTIFICATIONS AFTER SUCCESSFUL MESSAGE SEND
      try {
        print('🔔 Sending notifications to other participants...');

        // ✅ FIXED: Ensure participants is List<String> for notification method
        final participantList = (participantsDynamic is List)
            ? participantsDynamic.map((item) => item.toString()).toList()
            : [];

        await _sendMessageNotification(
          chatRoomId: chatRoomId,
          senderId: senderId,
          senderName: senderName ?? 'User',
          messageContent: content,
          messageType: type,
          participants: participantList.cast(), // ✅ Now definitely List<String>
        );
        print('✅ Notifications sent successfully');
      } catch (e) {
        print('❌ Notification failed (non-critical): $e');
        // Don't throw - notifications shouldn't block message sending
      }
    } catch (e) {
      print('❌ FAILED to send message: $e');
      print('   Chat Room ID: $chatRoomId');
      print('   Sender ID: $senderId');
      print('   Content: $content');

      // If online sending fails, save to offline queue as fallback
      final isConnected = await _connectivityService.checkConnection();
      if (!isConnected) {
        print('📶 Connection lost during send - saving to offline queue');
        final offlineMessage = {
          'id': _uuid.v4(),
          'chatRoomId': chatRoomId,
          'senderId': senderId,
          'senderName': senderName ?? 'User',
          'type': type.name,
          'content': content,
          'fileUrl': fileUrl,
          'replyTo': replyTo,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isOffline': true,
          'pendingSync': true,
          'createdAt': DateTime.now().toIso8601String(),
        };
        await OfflineQueueManager.addMessage(offlineMessage);
        print('💾 Message saved to offline queue after send failure: $content');
      } else {
        throw Exception(
          'Failed to send message to $chatRoomId: ${e.toString()}',
        );
      }
    }
  }

  // ========== OFFLINE QUEUE MANAGEMENT ==========

  /// Sync all pending offline messages when connection is restored
  Future<void> syncOfflineMessages() async {
    try {
      final isConnected = await _connectivityService.checkConnection();
      if (!isConnected) {
        print('📶 No connection available for syncing');
        return;
      }

      final pendingMessages = await OfflineQueueManager.getQueuedMessages();
      print('🔄 Syncing ${pendingMessages.length} offline messages...');

      if (pendingMessages.isEmpty) {
        print('✅ No pending messages to sync');
        return;
      }

      int successCount = 0;
      int failCount = 0;

      for (final message in pendingMessages) {
        try {
          // Convert offline message to online format and send
          await sendMessage(
            chatRoomId: message['chatRoomId'] as String,
            senderId: message['senderId'] as String,
            senderName: message['senderName'] as String?,
            type: MessageType.values.firstWhere(
              (e) => e.name == message['type'],
              orElse: () => MessageType.text,
            ),
            content: message['content'] as String,
            fileUrl: message['fileUrl'] as String?,
            replyTo: message['replyTo'] as String?,
            mentions: [],
            recipientId: '',
          );

          // Remove from queue after successful send
          await OfflineQueueManager.removeMessage(message['id'] as String);
          successCount++;
          print('✅ Synced message: ${message['content']}');
        } catch (e) {
          failCount++;
          print('❌ Failed to sync message ${message['id']}: $e');

          // Keep message in queue for retry later
        }
      }

      print('🔄 Sync completed: $successCount successful, $failCount failed');
    } catch (e) {
      print('❌ Error during offline message sync: $e');
    }
  }

  /// Get offline queue count for UI indicators
  Future<int> getOfflineQueueCount() async {
    return await OfflineQueueManager.getQueueCount();
  }

  /// Clear offline queue (use with caution)
  Future<void> clearOfflineQueue() async {
    await offlineQueueManager.clearQueue();
    print('🧹 Offline queue cleared');
  }

  // ========== ENHANCED MESSAGE METHODS WITH OFFLINE SUPPORT ==========

  Future<void> sendTextMessage({
    required String chatRoomId,
    required String senderId,
    required String senderName,
    required String content,
    String? replyTo,
    List<String> mentions = const [],
  }) async {
    try {
      // Check connectivity first
      final isConnected = await _connectivityService.checkConnection();

      if (!isConnected) {
        print('📶 Offline - queuing text message');
        final offlineMessage = {
          'id': _uuid.v4(),
          'chatRoomId': chatRoomId,
          'senderId': senderId,
          'senderName': senderName,
          'type': MessageType.text.name,
          'content': content,
          'replyTo': replyTo,
          'mentions': mentions,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isOffline': true,
          'pendingSync': true,
          'createdAt': DateTime.now().toIso8601String(),
        };

        await OfflineQueueManager.addMessage(offlineMessage);
        return;
      }

      final message = Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderId: senderId,
        senderName: senderName,
        content: content,
        timestamp: DateTime.now(),
        type: MessageType.text,
        replyTo: replyTo,
        mentions: mentions,
        isDelivered: true,
        chatId: chatRoomId,
      );

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(message.id)
          .set(message.toMap());

      // If this is a reply, update the parent message's reply count
      if (replyTo != null && replyTo.isNotEmpty) {
        await _incrementReplyCount(chatRoomId, replyTo);
      }

      await _updateLastMessage(chatRoomId, content);
      await _notifyMentions(mentions, chatRoomId, senderId, content);

      // ✅ ADDED: SEND NOTIFICATIONS AFTER SUCCESSFUL MESSAGE SEND
      try {
        print('🔔 Sending text message notifications...');
        final chatRoomDoc = await _firestore
            .collection('chatRooms')
            .doc(chatRoomId)
            .get();
        if (chatRoomDoc.exists) {
          final participants = _extractParticipants(chatRoomDoc.data()!);
          await _sendMessageNotification(
            chatRoomId: chatRoomId,
            senderId: senderId,
            senderName: senderName,
            messageContent: content,
            messageType: MessageType.text,
            participants: participants,
          );

          // Send mention notifications if any
          if (mentions.isNotEmpty) {
            await _sendMentionNotification(
              chatRoomId: chatRoomId,
              senderId: senderId,
              senderName: senderName,
              messageContent: content,
              mentionedUsers: mentions,
            );
          }
        }
        print('✅ Text message notifications sent successfully');
      } catch (e) {
        print('❌ Text message notification failed: $e');
        // Don't throw - notifications shouldn't block message sending
      }

      // Stop typing indicator after sending message
      await sendTypingIndicator(
        chatRoomId: chatRoomId,
        userId: senderId,
        userName: senderName,
        isTyping: false,
      );
    } catch (e) {
      print('❌ Error in sendTextMessage: $e');
      // Fallback to offline queue
      final isConnected = await _connectivityService.checkConnection();
      if (!isConnected) {
        final offlineMessage = {
          'id': _uuid.v4(),
          'chatRoomId': chatRoomId,
          'senderId': senderId,
          'senderName': senderName,
          'type': MessageType.text.name,
          'content': content,
          'replyTo': replyTo,
          'mentions': mentions,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'isOffline': true,
          'pendingSync': true,
          'createdAt': DateTime.now().toIso8601String(),
        };
        await OfflineQueueManager.addMessage(offlineMessage);
      } else {
        rethrow;
      }
    }
  }

  Future<String> createDirectChatRoom({
    required String currentUserId,
    required String otherUserId,
    String? otherUserName,
  }) async {
    try {
      final participants = [currentUserId, otherUserId]..sort();
      final chatRoomId = 'direct_${participants.join('_')}';

      final existingRoom = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (existingRoom.exists) {
        print('✅ Chat room already exists: $chatRoomId');
        return chatRoomId;
      }

      // Create new direct chat room
      final chatRoomData = {
        'id': chatRoomId,
        'name': otherUserName ?? 'Direct Chat',
        'type': 'direct',
        'participants': participants,
        'createdBy': currentUserId,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'lastMessageSenderId': '',
        'unreadCounts': {currentUserId: 0, otherUserId: 0},
        'isGroup': false,
        'adminId': currentUserId,
      };

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .set(chatRoomData);

      print('✅ Direct chat room created: $chatRoomId');
      return chatRoomId;
    } catch (e) {
      print('❌ Error creating direct chat room: $e');
      throw Exception('Failed to create chat room: $e');
    }
  }

  /// Ensure chat room exists - automatically creates if it doesn't
  Future<String> ensureChatRoomExists(String user1, String user2) async {
    final participants = [user1, user2]..sort();
    final chatRoomId = 'direct_${participants.join('_')}';

    try {
      final doc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (!doc.exists) {
        print('🆕 Creating new chat room: $chatRoomId');
        await _firestore.collection('chatRooms').doc(chatRoomId).set({
          'id': chatRoomId,
          'name': 'Direct Chat',
          'participants': participants,
          'createdBy': user1,
          'createdAt': FieldValue.serverTimestamp(),
          'lastMessage': '',
          'lastMessageTimestamp': FieldValue.serverTimestamp(),
          'lastMessageSenderId': '',
          'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
          'type': 'direct',
          'isGroup': false,
          'unreadCounts': {user1: 0, user2: 0},
        });
        print('✅ New chat room created: $chatRoomId');
      } else {
        print('✅ Chat room already exists: $chatRoomId');
      }

      return chatRoomId;
    } catch (e) {
      print('❌ Error ensuring chat room exists: $e');
      throw Exception('Failed to ensure chat room exists: $e');
    }
  }

  /// Create a group chat room
  Future<String> createGroupChatRoom({
    required String name,
    required String adminId,
    required List<String> participants,
    String? description,
    String? groupImageUrl,
  }) async {
    try {
      final chatRoomId = _uuid.v4();

      final chatRoomData = {
        'id': chatRoomId,
        'name': name,
        'type': 'group',
        'participants': participants,
        'createdBy': adminId,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'lastMessageSenderId': '',
        'description': description,
        'groupImageUrl': groupImageUrl,
        'unreadCounts': _createUnreadCounts(participants),
        'isGroup': true,
        'adminId': adminId,
        'moderators': [adminId],
        'settings': {
          'allowInvites': true,
          'allowMedia': true,
          'allowPolls': true,
        },
      };

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .set(chatRoomData);

      print('✅ Group chat room created: $chatRoomId');
      return chatRoomId;
    } catch (e) {
      print('❌ Error creating group chat room: $e');
      throw Exception('Failed to create group chat room: $e');
    }
  }

  /// Create a specific chat room with custom ID (for testing)
  Future<void> createSpecificChatRoom({
    required String chatRoomId,
    required String name,
    required String createdBy,
    required List<String> participants,
    String type = 'direct',
  }) async {
    try {
      final chatRoomData = {
        'id': chatRoomId,
        'name': name,
        'type': type,
        'participants': participants,
        'createdBy': createdBy,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'lastMessageSenderId': '',
        'unreadCounts': _createUnreadCounts(participants),
        'isGroup': type == 'group',
        'adminId': createdBy,
      };

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .set(chatRoomData);

      print('✅ Specific chat room created: $chatRoomId');
    } catch (e) {
      print('❌ Error creating specific chat room: $e');
      throw Exception('Failed to create specific chat room: $e');
    }
  }

  /// Helper method to create unread counts map
  Map<String, int> _createUnreadCounts(List<String> participants) {
    final Map<String, int> unreadCounts = {};
    for (final participant in participants) {
      unreadCounts[participant] = 0;
    }
    return unreadCounts;
  }

  // ========== CHAT ROOM MANAGEMENT METHODS ==========

  /// Add participant to chat room
  Future<void> addParticipantToChatRoom({
    required String chatRoomId,
    required String userId,
    required String userName,
  }) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'participants': FieldValue.arrayUnion([userId]),
        'unreadCounts.$userId': 0,
      });

      // Send system message about new participant
      await sendSystemMessage(
        chatRoomId: chatRoomId,
        content: '$userName joined the chat',
      );

      print('✅ User $userName added to chat room $chatRoomId');
    } catch (e) {
      print('❌ Error adding participant: $e');
      throw Exception('Failed to add participant: $e');
    }
  }

  /// Remove participant from chat room
  Future<void> removeParticipantFromChatRoom({
    required String chatRoomId,
    required String userId,
    required String userName,
  }) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'participants': FieldValue.arrayRemove([userId]),
        'unreadCounts.$userId': FieldValue.delete(),
      });

      // Send system message about participant leaving
      await sendSystemMessage(
        chatRoomId: chatRoomId,
        content: '$userName left the chat',
      );

      print('✅ User $userName removed from chat room $chatRoomId');
    } catch (e) {
      print('❌ Error removing participant: $e');
      throw Exception('Failed to remove participant: $e');
    }
  }

  /// Update chat room settings
  Future<void> updateChatRoomSettings({
    required String chatRoomId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'settings': settings,
      });

      print('✅ Chat room settings updated for $chatRoomId');
    } catch (e) {
      print('❌ Error updating chat room settings: $e');
      throw Exception('Failed to update chat room settings: $e');
    }
  }

  /// Delete chat room (admin only)
  /// Delete or archive a chat room for a specific user - FIXED VERSION
  Future<void> deleteChatRoom(String chatRoomId, String userId) async {
    try {
      print(
        '🗑️ Attempting to delete chat room: $chatRoomId for user: $userId',
      );

      final chatRoomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (!chatRoomDoc.exists) {
        throw Exception('Chat room not found');
      }

      final chatRoomData = chatRoomDoc.data()!;
      final isDirect = chatRoomData['type'] == 'direct';
      final participants = List<String>.from(
        chatRoomData['participants'] ?? [],
      );

      if (isDirect) {
        // ✅ FIXED: For direct chats - archive the conversation
        await _firestore.collection('chatRooms').doc(chatRoomId).update({
          'archivedBy': FieldValue.arrayUnion([userId]),
          'archivedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Direct chat archived successfully for user: $userId');
      } else {
        // ✅ FIXED: For groups/channels - remove user from participants
        await _firestore.collection('chatRooms').doc(chatRoomId).update({
          'participants': FieldValue.arrayRemove([userId]),
          'deletedBy': FieldValue.arrayUnion([userId]),
          'deletedAt': FieldValue.serverTimestamp(),
        });

        // Also remove from unread counts if it exists
        await _firestore.collection('chatRooms').doc(chatRoomId).update({
          'unreadCounts.$userId': FieldValue.delete(),
        });

        print('✅ User removed from group/channel successfully: $userId');
      }

      // ✅ ADDED: Force refresh the chat list by triggering a state update
      // This ensures the UI updates immediately
      print('🔄 Chat room deletion completed - UI should update');
    } catch (e) {
      print('❌ Error deleting chat room: $e');
      throw Exception('Failed to delete chat room: $e');
    }
  }

  /// Debug method to check chat room status
  Future<void> debugChatRoomStatus(String chatRoomId, String userId) async {
    try {
      final chatRoomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (chatRoomDoc.exists) {
        final data = chatRoomDoc.data()!;
        final archivedBy = List<String>.from(data['archivedBy'] ?? []);
        final deletedBy = List<String>.from(data['deletedBy'] ?? []);
        final participants = List<String>.from(data['participants'] ?? []);

        print('🔍 CHAT ROOM DEBUG:');
        print('   ID: $chatRoomId');
        print('   Participants: $participants');
        print('   User is participant: ${participants.contains(userId)}');
        print('   Archived by: $archivedBy');
        print('   User archived it: ${archivedBy.contains(userId)}');
        print('   Deleted by: $deletedBy');
        print('   User deleted it: ${deletedBy.contains(userId)}');
      } else {
        print('❌ Chat room not found: $chatRoomId');
      }
    } catch (e) {
      print('❌ Debug error: $e');
    }
  }

  Future<void> testChatRoomCreationAndMessage() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        print('❌ User not logged in');
        return;
      }

      print('🚀 STARTING CHAT ROOM TEST...');

      // Create a test chat room
      final testChatRoomId = await createDirectChatRoom(
        currentUserId: currentUser.uid,
        otherUserId: 'test_user_${DateTime.now().millisecondsSinceEpoch}',
        otherUserName: 'Test User',
      );

      // Wait a bit for creation to complete
      await Future.delayed(const Duration(seconds: 2));

      // Debug the chat room
      await debugChatRoom(testChatRoomId);

      // Send a test message
      await sendMessage(
        chatRoomId: testChatRoomId,
        senderId: currentUser.uid,
        type: MessageType.text,
        content: 'Hello, this is a test message!',
        mentions: [],
        recipientId: '',
      );

      print('✅ TEST COMPLETED SUCCESSFULLY!');
    } catch (e) {
      print('❌ TEST FAILED: $e');
    }
  }

  void fixItNow() async {
    final firestore = FirebaseFirestore.instance;
    const actualChatRoomId =
        'direct_VwKerZe5o3PzNXtMj5j9qXgqWNB3_zEMPWOzrDpWm5NqcLgzbFfhHMel2';

    await firestore.collection('chatRooms').doc(actualChatRoomId).set({
      'id': actualChatRoomId,
      'name': 'Direct Chat',
      'participants': [
        'VwKerZe5o3PzNXtMj5j9qXgqWNB3',
        'zEMPWOzrDpWm5NqcLgzbFfhHMel2',
      ],
      'createdBy': 'VwKerZe5o3PzNXtMj5j9qXgqWNB3',
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
      'lastMessageTimestamp': FieldValue.serverTimestamp(),
      'type': 'direct',
      'isGroup': false,
    });

    print('✅ CREATED: $actualChatRoomId');
  }

  // ========== SYSTEM MESSAGE METHOD ==========

  Future<void> sendSystemMessage({
    required String chatRoomId,
    required String content,
  }) async {
    try {
      final messageId = _uuid.v4();
      final message = {
        'id': messageId,
        'chatRoomId': chatRoomId,
        'senderId': 'system',
        'type': MessageType.system.name,
        'content': content,
        'timestamp': FieldValue.serverTimestamp(),
        'isEdited': false,
        'isDeleted': false,
        'readBy': [],
        'isSystemMessage': true,
      };

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .set(message);

      // Update last message in chat room
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'lastMessage': content,
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'lastMessageSenderId': 'system',
      });
    } catch (e) {
      print('Error sending system message: $e');
    }
  }

  // ========== SEARCH & FILTER METHODS ==========

  /// Search messages within a specific chat room
  Stream<List<Message>> searchMessagesInChatRoom({
    required String chatRoomId,
    required String query,
    String? senderId,
    MessageType? messageType,
    DateTime? startDate,
    DateTime? endDate,
    bool includeReplies = true,
  }) {
    CollectionReference messagesRef = _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages');

    Query searchQuery = messagesRef
        .where('content', isGreaterThanOrEqualTo: query)
        .where('content', isLessThanOrEqualTo: query + '\uf8ff')
        .orderBy('content')
        .orderBy('timestamp', descending: true)
        .limit(50);

    // Apply filters
    if (senderId != null) {
      searchQuery = searchQuery.where('senderId', isEqualTo: senderId);
    }

    if (messageType != null) {
      searchQuery = searchQuery.where(
        'type',
        isEqualTo: messageType.toString(),
      );
    }

    if (startDate != null) {
      searchQuery = searchQuery.where(
        'timestamp',
        isGreaterThanOrEqualTo: startDate,
      );
    }

    if (endDate != null) {
      searchQuery = searchQuery.where(
        'timestamp',
        isLessThanOrEqualTo: endDate,
      );
    }

    if (!includeReplies) {
      searchQuery = searchQuery.where('replyTo', isNull: true);
    }

    return searchQuery.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => Message.fromMap(doc.data() as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Search across all user's chat rooms
  Stream<List<Message>> searchAllMessages({
    required String userId,
    required String query,
    String? chatRoomId,
    String? senderId,
    MessageType? messageType,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) {
    // First get all chat rooms the user is part of
    return _firestore
        .collection('chatRooms')
        .where('participants', arrayContains: userId)
        .snapshots()
        .asyncMap((chatRoomsSnapshot) async {
          List<Message> allResults = [];

          // Search in each chat room
          for (final chatRoomDoc in chatRoomsSnapshot.docs) {
            final currentChatRoomId = chatRoomDoc.id;

            // Skip if specific chat room filter is applied and doesn't match
            if (chatRoomId != null && chatRoomId != currentChatRoomId) {
              continue;
            }

            CollectionReference messagesRef = _firestore
                .collection('chatRooms')
                .doc(currentChatRoomId)
                .collection('messages');

            Query searchQuery = messagesRef
                .where('content', isGreaterThanOrEqualTo: query)
                .where('content', isLessThanOrEqualTo: query + '\uf8ff')
                .orderBy('content')
                .orderBy('timestamp', descending: true)
                .limit(limit);

            // Apply additional filters
            if (senderId != null) {
              searchQuery = searchQuery.where('senderId', isEqualTo: senderId);
            }

            if (messageType != null) {
              searchQuery = searchQuery.where(
                'type',
                isEqualTo: messageType.toString(),
              );
            }

            if (startDate != null) {
              searchQuery = searchQuery.where(
                'timestamp',
                isGreaterThanOrEqualTo: startDate,
              );
            }

            if (endDate != null) {
              searchQuery = searchQuery.where(
                'timestamp',
                isLessThanOrEqualTo: endDate,
              );
            }

            final messagesSnapshot = await searchQuery.get();
            final messages = messagesSnapshot.docs
                .map(
                  (doc) => Message.fromMap(doc.data() as Map<String, dynamic>),
                )
                .toList();

            allResults.addAll(messages);
          }

          // Sort all results by timestamp (newest first)
          allResults.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          return allResults.take(limit).toList();
        });
  }

  /// Search chat rooms by name or participant
  Stream<List<ChatRoom>> searchChatRooms({
    required String userId,
    required String query,
    bool? isGroup,
    int limit = 50,
  }) {
    CollectionReference chatRoomsRef = _firestore.collection('chatRooms');

    Query searchQuery = chatRoomsRef
        .where('participants', arrayContains: userId)
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: query + '\uf8ff')
        .orderBy('name')
        .orderBy('lastMessageTime', descending: true)
        .limit(limit);

    if (isGroup != null) {
      searchQuery = searchQuery.where('isGroup', isEqualTo: isGroup);
    }

    return searchQuery.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => ChatRoom.fromMap(doc.data() as Map<String, dynamic>))
          .toList(),
    );
  }
  // ========== NOTIFICATION METHODS ==========

  /// Send push notification to other participants when a message is sent
  Future<void> _sendMessageNotification({
    required String chatRoomId,
    required String senderId,
    required String senderName,
    required String messageContent,
    required MessageType messageType,
    required List<String> participants,
  }) async {
    try {
      // Don't send notification to sender
      final recipients = participants.where((id) => id != senderId).toList();

      if (recipients.isEmpty) return;

      print('🔔 Sending notification to ${recipients.length} users');

      // Get FCM tokens for recipients (you'll need to implement this)
      for (final recipientId in recipients) {
        try {
          await _sendPushNotification(
            targetUserId: recipientId,
            title: senderName,
            body: _getNotificationBody(messageType, messageContent),
            data: {
              'type': 'new_message',
              'chatRoomId': chatRoomId,
              'senderId': senderId,
              'senderName': senderName,
              'messageId': _uuid.v4(),
              'messageType': messageType.name,
              'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
            },
          );
        } catch (e) {
          print('❌ Failed to send notification to $recipientId: $e');
        }
      }
    } catch (e) {
      print('❌ Error in message notification: $e');
      // Don't throw - notifications shouldn't block message sending
    }
  }

  /// Send push notification for mentions
  Future<void> _sendMentionNotification({
    required String chatRoomId,
    required String senderId,
    required String senderName,
    required String messageContent,
    required List<String> mentionedUsers,
  }) async {
    try {
      for (final mentionedUserId in mentionedUsers) {
        try {
          await _sendPushNotification(
            targetUserId: mentionedUserId,
            title: '$senderName mentioned you',
            body: messageContent.length > 100
                ? '${messageContent.substring(0, 100)}...'
                : messageContent,
            data: {
              'type': 'mention',
              'chatRoomId': chatRoomId,
              'senderId': senderId,
              'senderName': senderName,
              'messageContent': messageContent,
              'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
            },
          );
          print('✅ Mention notification sent to $mentionedUserId');
        } catch (e) {
          print('❌ Failed to send mention notification: $e');
        }
      }
    } catch (e) {
      print('❌ Error in mention notification: $e');
    }
  }

  /// Send push notification for file shares
  Future<void> _sendFileNotification({
    required String chatRoomId,
    required String senderId,
    required String senderName,
    required String fileName,
    required MessageType fileType,
    required List<String> participants,
  }) async {
    try {
      final recipients = participants.where((id) => id != senderId).toList();

      for (final recipientId in recipients) {
        try {
          await _sendPushNotification(
            targetUserId: recipientId,
            title: senderName,
            body: _getFileNotificationBody(fileType, fileName),
            data: {
              'type': 'file_share',
              'chatRoomId': chatRoomId,
              'senderId': senderId,
              'senderName': senderName,
              'fileName': fileName,
              'fileType': fileType.name,
              'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
            },
          );
        } catch (e) {
          print('❌ Failed to send file notification: $e');
        }
      }
    } catch (e) {
      print('❌ Error in file notification: $e');
    }
  }

  /// Helper method to send push notification via FCM
  Future<void> _sendPushNotification({
    required String targetUserId,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    try {
      // TODO: Implement actual FCM send logic
      // This would typically call your backend or use Firebase Functions

      print('📤 Sending FCM notification:');
      print('   To: $targetUserId');
      print('   Title: $title');
      print('   Body: $body');
      print('   Data: $data');

      // Example implementation (you'll need to adapt this):
      /*
    await _firestore.collection('notifications').add({
      'targetUserId': targetUserId,
      'title': title,
      'body': body,
      'data': data,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
    });
    */
    } catch (e) {
      print('❌ FCM notification error: $e');
      throw e;
    }
  }

  /// Get notification body based on message type
  String _getNotificationBody(MessageType type, String content) {
    switch (type) {
      case MessageType.image:
        return '📷 Sent an image';
      case MessageType.video:
        return '🎥 Sent a video';
      case MessageType.audio:
        return '🎵 Sent an audio message';
      case MessageType.file:
        return '📎 Sent a file';
      case MessageType.system:
        return content;
      default:
        return content.length > 100
            ? '${content.substring(0, 100)}...'
            : content;
    }
  }

  /// Get file notification body
  String _getFileNotificationBody(MessageType fileType, String fileName) {
    switch (fileType) {
      case MessageType.image:
        return '📷 Shared image: $fileName';
      case MessageType.video:
        return '🎥 Shared video: $fileName';
      case MessageType.audio:
        return '🎵 Shared audio: $fileName';
      case MessageType.file:
        return '📎 Shared file: $fileName';
      default:
        return 'Shared: $fileName';
    }
  }

  /// Get messages by type (images, files, etc.)
  Stream<List<Message>> getMessagesByType({
    required String chatRoomId,
    required MessageType type,
    int limit = 50,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('type', isEqualTo: type.toString())
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList(),
        );
  }

  Future<String> uploadFile(File file, String fileName) async {
    try {
      final Reference storageRef = _storage
          .ref()
          .child('chat_files')
          .child('${DateTime.now().millisecondsSinceEpoch}_$fileName');

      final UploadTask uploadTask = storageRef.putFile(file);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }

  Future<void> debugChatRoom(String chatRoomId) async {
    try {
      print('🔍 DEEP DEBUGGING CHAT ROOM: $chatRoomId');

      // 1. Check if collection exists
      print('1. Checking chatRooms collection...');
      final collections = await _firestore
          .collection('chatRooms')
          .limit(1)
          .get();
      print(
        '✅ chatRooms collection exists with ${collections.docs.length} documents',
      );

      // 2. Check specific chat room
      print('2. Checking specific chat room...');
      final doc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();
      print('❌ Chat Room exists: ${doc.exists}');

      if (!doc.exists) {
        print('🚨 CHAT ROOM DOCUMENT DOES NOT EXIST!');
        print('💡 Possible reasons:');
        print('   - Chat room was never created');
        print('   - Chat room was deleted');
        print('   - Wrong chatRoomId provided');
        print('   - Different Firestore project/database');

        // 3. List all existing chat rooms to see what's available
        print('3. Listing all existing chat rooms:');
        final allRooms = await _firestore.collection('chatRooms').get();
        print('Total chat rooms in database: ${allRooms.docs.length}');

        for (final room in allRooms.docs) {
          print('   - ${room.id}: ${room.data()['name'] ?? 'No name'}');
        }
      } else {
        final data = doc.data()!;
        print('✅ Chat room data:');
        print('   Name: ${data['name']}');
        print('   Participants: ${data['participants']}');
        print('   Created By: ${data['createdBy']}');
      }
    } catch (e) {
      print('🚨 Debug error: $e');
    }
  }

  void getExactChatRoomId() async {
    try {
      final allRooms = await FirebaseFirestore.instance
          .collection('chatRooms')
          .get();
      print('=== EXACT CHAT ROOM ID ===');
      for (final room in allRooms.docs) {
        print('USE THIS EXACT ID: "${room.id}"');
        print('Chat Room Name: ${room.data()['name']}');
      }
      print('==========================');
    } catch (e) {
      print('Error: $e');
    }
  }

  // In your screen or widget where you send messages
  void onSendMessagePressed() async {
    try {
      final existingChatRoomId =
          'direct_MMNPHQwmjHXEJFpSgYUE70OUGcz2_VwKerZe5o3PzNXtMj5j9qXgqWNB3'; // ← Use the exact ID

      final senderId = FirebaseAuth.instance.currentUser!.uid;

      await debugChatRoom(existingChatRoomId);
      await sendMessage(
        chatRoomId: existingChatRoomId,
        senderId: senderId,
        type: MessageType.text,
        content: 'Hello world',
        mentions: [],
        recipientId: '',
      );
    } catch (e) {
      print('Error: $e');
    }
  }

  Future<void> testFixedSendMessage() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      // This will now automatically create the chat room if needed
      await sendMessage(
        chatRoomId:
            'direct_VwKerZe5o3PzNXtMj5j9qXgqWNB3_zEMPWOzrDpWm5NqcLgzbFfhHMel2',
        senderId: currentUser.uid,
        type: MessageType.text,
        content: 'Test message with auto-creation!',
        mentions: [],
        recipientId: '',
      );

      print('✅ SUCCESS! Message sent with auto chat room creation');
    } catch (e) {
      print('❌ Error: $e');
    }
  }

  /// Helper method to safely extract participants from chat room data
  List<String> _extractParticipants(Map<String, dynamic> chatRoomData) {
    try {
      final participantsDynamic = chatRoomData['participants'];

      if (participantsDynamic == null) {
        print('⚠️ Participants field is null');
        return [];
      }

      if (participantsDynamic is List) {
        // Safely convert each item to String
        final participants = <String>[];
        for (final item in participantsDynamic) {
          if (item is String) {
            participants.add(item);
          } else {
            print(
              '⚠️ Non-string participant found: $item (type: ${item.runtimeType})',
            );
            participants.add(item.toString());
          }
        }
        return participants;
      } else {
        print(
          '❌ Participants is not a List: ${participantsDynamic.runtimeType}',
        );
        return [];
      }
    } catch (e) {
      print('❌ Error extracting participants: $e');
      return [];
    }
  }

  /// Get messages with media (images, videos, files)
  Stream<List<Message>> getMediaMessages({
    required String chatRoomId,
    List<MessageType> types = const [
      MessageType.image,
      MessageType.video,
      MessageType.file,
      MessageType.audio,
    ],
    int limit = 100,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(limit * 2)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return Message.fromMap(data);
              })
              .where((message) => types.contains(message.type))
              .take(limit)
              .toList(),
        );
  }

  /// Get messages from a specific user in a chat room
  Stream<List<Message>> getMessagesFromUser({
    required String chatRoomId,
    required String senderId,
    int limit = 50,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('senderId', isEqualTo: senderId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            // ✅ FIX: Cast to Map<String, dynamic>
            final data = doc.data() as Map<String, dynamic>;
            return Message.fromMap(data);
          }).toList(),
        );
  }

  /// Get messages within a date range
  Stream<List<Message>> getMessagesByDateRange({
    required String chatRoomId,
    required DateTime startDate,
    required DateTime endDate,
    int limit = 100,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('timestamp', isGreaterThanOrEqualTo: startDate)
        .where('timestamp', isLessThanOrEqualTo: endDate)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList(),
        );
  }

  /// Get unread messages for a user
  Stream<List<Message>> getUnreadMessages({
    required String chatRoomId,
    required String userId,
    int limit = 50,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(limit * 2) // Get more to filter client-side
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Message.fromMap(doc.data()))
              .where((message) => !message.readBy.contains(userId))
              .take(limit)
              .toList(),
        );
  }

  /// Get messages with mentions for a user
  Stream<List<Message>> getMentionedMessages({
    required String chatRoomId,
    required String userId,
    int limit = 50,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('mentions', arrayContains: userId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList(),
        );
  }

  Future<void> sendReply({
    required String chatRoomId,
    required String parentMessageId,
    required String senderId,
    required String senderName,
    required String content,
    List<String> mentions = const [],
  }) async {
    // First, get the parent message to ensure it exists
    final parentMessageRef = _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(parentMessageId);

    final parentMessageDoc = await parentMessageRef.get();
    if (!parentMessageDoc.exists) {
      throw Exception('Parent message not found');
    }

    // Create the reply message
    final replyMessage = Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: senderId,
      senderName: senderName,
      content: content,
      timestamp: DateTime.now(),
      type: MessageType.text,
      replyTo: parentMessageId, // Link to parent message
      mentions: mentions,
      isDelivered: true,
      chatId: chatRoomId,
    );

    // Add the reply to the messages collection
    await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(replyMessage.id)
        .set(replyMessage.toMap());

    // Update the parent message's reply count
    await _incrementReplyCount(chatRoomId, parentMessageId);

    await _updateLastMessage(chatRoomId, 'Re: $content');
    await _notifyMentions(mentions, chatRoomId, senderId, content);

    // Stop typing indicator
    await sendTypingIndicator(
      chatRoomId: chatRoomId,
      userId: senderId,
      userName: senderName,
      isTyping: false,
    );
  }

  Future<void> _updateLastMessage(String chatRoomId, String lastMessage) async {
    await _firestore.collection('chatRooms').doc(chatRoomId).update({
      'lastMessage': lastMessage,
      'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> _notifyMentions(
    List<String> mentions,
    String chatRoomId,
    String senderId,
    String content,
  ) async {
    for (final mention in mentions) {
      // Add your notification logic here
      print('Notifying user: $mention about mention in chat: $chatRoomId');
    }
  }

  Future<void> sendTypingIndicator({
    required String chatRoomId,
    required String userId,
    required String userName,
    required bool isTyping,
  }) async {
    final typingRef = _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('typingIndicators')
        .doc(userId);

    if (isTyping) {
      await typingRef.set({
        'userId': userId,
        'userName': userName,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'isTyping': true,
      });

      // Schedule cleanup after 5 seconds
      Future.delayed(const Duration(seconds: 5), () {
        _cleanupTypingIndicators(chatRoomId);
      });
    } else {
      await typingRef.delete();
    }
  }

  Future<void> _cleanupTypingIndicators(String chatRoomId) async {
    final fiveSecondsAgo = DateTime.now().subtract(const Duration(seconds: 5));
    final typingSnapshot = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('typingIndicators')
        .get();

    final batch = _firestore.batch();
    bool hasExpiredIndicators = false;

    for (final doc in typingSnapshot.docs) {
      final timestamp = DateTime.fromMillisecondsSinceEpoch(
        doc.data()['timestamp'],
      );
      if (timestamp.isBefore(fiveSecondsAgo)) {
        batch.delete(doc.reference);
        hasExpiredIndicators = true;
      }
    }

    if (hasExpiredIndicators) {
      await batch.commit();
    }
  }

  Stream<List<ChatRoom>> getChatRooms(String userId) {
    return _firestore
        .collection('chatRooms')
        .where('participants', arrayContains: userId)
        .orderBy('lastMessageTimestamp', descending: true)
        .snapshots()
        .handleError((error) {
          print('🚨 FIRESTORE ERROR in getChatRooms: $error');
          print('📱 User ID: $userId');
          return Stream.value([]); // Return empty list instead of error
        })
        .map((snapshot) {
          print('📊 Firestore returned ${snapshot.docs.length} chat rooms');
          try {
            final chatRooms = snapshot.docs
                .map((doc) {
                  try {
                    final data = doc.data();
                    print('📄 Chat room data: ${doc.id} - ${data['name']}');
                    return ChatRoom.fromMap(data);
                  } catch (e) {
                    print('❌ Error parsing chat room ${doc.id}: $e');
                    print('   Data: ${doc.data()}');
                    return null;
                  }
                })
                .where((chatRoom) => chatRoom != null)
                .cast<ChatRoom>()
                .toList();

            print('✅ Successfully parsed ${chatRooms.length} chat rooms');
            return chatRooms;
          } catch (e) {
            print('❌ Error in map transformation: $e');
            return [];
          }
        });
  }

  Future<void> debugUserChatRooms(String userId) async {
    try {
      print('🔍 DEBUGGING CHAT ROOMS FOR USER: $userId');

      // Check if user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      print('👤 Current Firebase user: ${currentUser?.uid}');

      // Get all chat rooms for this user
      final snapshot = await _firestore
          .collection('chatRooms')
          .where('participants', arrayContains: userId)
          .get();

      print('📊 Found ${snapshot.docs.length} chat rooms for user $userId');

      for (final doc in snapshot.docs) {
        final data = doc.data();
        print('---');
        print('Chat Room ID: ${doc.id}');
        print('Name: ${data['name']}');
        print('Participants: ${data['participants']}');
        print('Type: ${data['type']}');
        print('Last Message: ${data['lastMessage']}');
        print(
          'Has lastMessageTimestamp: ${data.containsKey('lastMessageTimestamp')}',
        );
        print('Has lastMessageTime: ${data.containsKey('lastMessageTime')}');

        // Try to parse as ChatRoom
        try {
          final chatRoom = ChatRoom.fromMap(data);
          print('✅ Successfully parsed as ChatRoom');
        } catch (e) {
          print('❌ Failed to parse as ChatRoom: $e');
        }
      }

      if (snapshot.docs.isEmpty) {
        print(
          '💡 No chat rooms found. User might not be in any conversations.',
        );
      }
    } catch (e) {
      print('🚨 Debug error: $e');
    }
  }

  Future<void> togglePinChatRoom(
    String chatRoomId,
    String userId,
    bool pin,
  ) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'pinnedBy': pin
            ? FieldValue.arrayUnion([userId])
            : FieldValue.arrayRemove([userId]),
        'pinnedAt': pin ? FieldValue.serverTimestamp() : FieldValue.delete(),
      });
      print('✅ Chat room ${pin ? 'pinned' : 'unpinned'} successfully');
    } catch (e) {
      print('❌ Error ${pin ? 'pinning' : 'unpinning'} chat room: $e');
      throw Exception('Failed to ${pin ? 'pin' : 'unpin'} chat room');
    }
  }

  Future<void> toggleMuteChatRoom(
    String chatRoomId,
    String userId,
    bool mute,
  ) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'mutedBy': mute
            ? FieldValue.arrayUnion([userId])
            : FieldValue.arrayRemove([userId]),
        'mutedAt': mute ? FieldValue.serverTimestamp() : FieldValue.delete(),
      });
      print('✅ Chat room ${mute ? 'muted' : 'unmuted'} successfully');
    } catch (e) {
      print('❌ Error ${mute ? 'muting' : 'unmuting'} chat room: $e');
      throw Exception('Failed to ${mute ? 'mute' : 'unmute'} chat room');
    }
  }

  Future<int> getUnreadMessageCount({
    required String chatRoomId,
    required String userId,
  }) async {
    final messagesSnapshot = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: userId) // Only others' messages
        .get();

    int unreadCount = 0;
    for (final doc in messagesSnapshot.docs) {
      final message = Message.fromMap(doc.data());
      if (!message.readBy.contains(userId)) {
        unreadCount++;
      }
    }
    return unreadCount;
  }

  Stream<List<Message>> getMessages(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          print('📨 Received ${snapshot.docs.length} messages for $chatRoomId');
          return snapshot.docs.map((doc) {
            try {
              // ✅ FIX: Cast to Map<String, dynamic> and ensure all required fields
              final data = doc.data() as Map<String, dynamic>;

              // Ensure required fields exist
              final validatedData = _validateMessageData(data);

              return Message.fromMap(validatedData);
            } catch (e) {
              print('❌ Error parsing message ${doc.id}: $e');
              print('   Data: ${doc.data()}');

              // Return placeholder for corrupted messages with ALL required fields
              return Message(
                id: doc.id,
                senderId: 'unknown',
                senderName: 'System',
                content: 'Error loading message',
                timestamp: DateTime.now(),
                type: MessageType.text,
                isDelivered: true,
                chatId: chatRoomId,
              );
            }
          }).toList();
        })
        .handleError((error) {
          print('🚨 Firestore stream error for $chatRoomId: $error');
          return <Message>[]; // Prevent UI crash
        });
  }

  /// Helper method to ensure message data has all required fields
  Map<String, dynamic> _validateMessageData(Map<String, dynamic> data) {
    // Ensure all required fields for Message.fromMap() exist
    return {
      'id': data['id'] ?? 'unknown',
      'senderId': data['senderId'] ?? 'unknown',
      'senderName': data['senderName'] ?? 'Unknown User',
      'content': data['content'] ?? '',
      'timestamp': data['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
      'type': data['type'] ?? 'text',
      'fileUrl': data['fileUrl'],
      'fileName': data['fileName'],
      'fileSize': data['fileSize'],
      'fileType': data['fileType'],
      'fileBytes': data['fileBytes'],
      'isRead': data['isRead'] ?? false,
      'replyTo': data['replyTo'],
      'replyCount': data['replyCount'] ?? 0,
      'readBy': List<String>.from(data['readBy'] ?? []),
      'readAt': data['readAt'],
      'isDelivered': data['isDelivered'] ?? false,
      'reactions': data['reactions'] ?? [],
      'mentions': data['mentions'] ?? [],
      'isEdited': data['isEdited'] ?? false,
      'editedAt': data['editedAt'],
      'chatId': data['chatId'] ?? data['chatRoomId'] ?? 'unknown',
      'fileStatus': data['fileStatus'] ?? 'none',
      'uploadProgress': data['uploadProgress'],
      'localFilePath': data['localFilePath'],

      // Security fields with defaults
      'isEncrypted': data['isEncrypted'] ?? false,
      'encryptedContent': data['encryptedContent'],
      'encryptionKey': data['encryptionKey'],
      'encryptionIv': data['encryptionIv'],
      'encryptionAlgorithm': data['encryptionAlgorithm'],
      'expiresAt': data['expiresAt'],
      'isExpired': data['isExpired'] ?? false,
      'isSelfDestructing': data['isSelfDestructing'] ?? false,
      'selfDestructDuration': data['selfDestructDuration'],
      'isRecalled': data['isRecalled'] ?? false,
      'recalledBy': data['recalledBy'],
      'recalledAt': data['recalledAt'],
      'originalContent': data['originalContent'],
      'screenshotDetected': data['screenshotDetected'] ?? false,
      'screenshotDetectedAt': data['screenshotDetectedAt'],
      'screenshotDetectedBy': data['screenshotDetectedBy'],
      'securityMetadata': data['securityMetadata'] ?? {},
    };
  }

  Future<void> debugMessageDelivery(String chatRoomId, String messageId) async {
    try {
      print('🔍 DEBUGGING MESSAGE DELIVERY...');

      // Check chat room
      final roomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();
      print('📋 Chat Room exists: ${roomDoc.exists}');
      if (roomDoc.exists) {
        print('   Last Message: ${roomDoc.data()?['lastMessage']}');
        print('   Participants: ${roomDoc.data()?['participants']}');
      }

      // Check specific message
      final messageDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .get();

      print('💬 Message exists: ${messageDoc.exists}');
      if (messageDoc.exists) {
        print('   Content: ${messageDoc.data()?['content']}');
        print('   Timestamp: ${messageDoc.data()?['timestamp']}');
      }

      // Check all messages count
      final allMessages = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .get();

      print('📊 Total messages in room: ${allMessages.docs.length}');
    } catch (e) {
      print('❌ Debug error: $e');
    }
  }

  Future<void> toggleReaction({
    required String chatRoomId,
    required String messageId,
    required String emoji,
    required String userId,
    required String userName,
  }) async {
    final messageRef = _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId);

    final messageDoc = await messageRef.get();
    if (messageDoc.exists) {
      final message = Message.fromMap(messageDoc.data()!);
      final existingReactions = message.reactions.toList();

      // Check if user already has this reaction
      final existingReactionIndex = existingReactions.indexWhere(
        (r) => r.userId == userId && r.emoji == emoji,
      );

      if (existingReactionIndex != -1) {
        // Remove existing reaction
        existingReactions.removeAt(existingReactionIndex);
      } else {
        // Remove any existing reaction from same user and add new one
        existingReactions.removeWhere((r) => r.userId == userId);
        existingReactions.add(
          Reaction(
            emoji: emoji,
            userId: userId,
            userName: userName,
            timestamp: DateTime.now(),
          ),
        );
      }

      await messageRef.update({
        'reactions': existingReactions.map((r) => r.toMap()).toList(),
      });
    }
  }

  Future<void> sendFileMessage({
    required String chatRoomId,
    required String senderId,
    required String senderName,
    required File file,
    required String fileName,
    required MessageType type,
    String? replyTo,
  }) async {
    try {
      final fileExtension = fileName.split('.').last;
      final storagePath =
          'chat_files/$chatRoomId/${DateTime.now().millisecondsSinceEpoch}.$fileExtension';

      final ref = _storage.ref().child(storagePath);
      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask;
      final fileUrl = await snapshot.ref.getDownloadURL();
      final fileSize = await _getFileSizeString(snapshot.bytesTransferred);

      final message = Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderId: senderId,
        senderName: senderName,
        content: _getFileMessageContent(type, fileName),
        timestamp: DateTime.now(),
        type: type,
        fileUrl: fileUrl,
        fileName: fileName,
        fileSize: fileSize,
        replyTo: replyTo,
        isDelivered: true,
        chatId: chatRoomId,
      );

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(message.id)
          .set(message.toMap());

      // If this is a reply, update the parent message's reply count
      if (replyTo != null && replyTo.isNotEmpty) {
        await _incrementReplyCount(chatRoomId, replyTo);
      }

      await _updateLastMessage(
        chatRoomId,
        _getFileMessageContent(type, fileName),
      );

      // Stop typing indicator after sending file
      await sendTypingIndicator(
        chatRoomId: chatRoomId,
        userId: senderId,
        userName: senderName,
        isTyping: false,
      );
    } catch (e) {
      throw Exception('File upload failed: $e');
    }
  }

  Stream<List<String>> getTypingUsers(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('typingIndicators')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => doc.data()['userName'] as String)
              .toList(),
        );
  }

  // Helper methods needed for the above methods
  Future<void> _incrementReplyCount(String chatRoomId, String messageId) async {
    final messageRef = _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId);

    await messageRef.update({'replyCount': FieldValue.increment(1)});
  }

  String _getFileMessageContent(MessageType type, String fileName) {
    switch (type) {
      case MessageType.image:
        return '📷 Image: $fileName';
      case MessageType.video:
        return '🎥 Video: $fileName';
      case MessageType.audio:
        return '🎵 Audio: $fileName';
      case MessageType.file:
        return '📎 File: $fileName';
      default:
        return 'Sent a file';
    }
  }

  Future<String> _getFileSizeString(int bytes) async {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1048576) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / 1048576).toStringAsFixed(1)} MB';
    }
  }

  /// Get all replies for a specific message (thread)
  Stream<List<Message>> getMessageReplies({
    required String chatRoomId,
    required String parentMessageId,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('replyTo', isEqualTo: parentMessageId)
        .orderBy('timestamp', descending: false) // Oldest first in threads
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList(),
        );
  }

  /// Get a specific message by ID
  Future<Message?> getMessage({
    required String chatRoomId,
    required String messageId,
  }) async {
    final messageDoc = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId)
        .get();

    if (messageDoc.exists) {
      return Message.fromMap(messageDoc.data()!);
    }
    return null;
  }

  /// Get messages with their replies (for displaying threads in main chat)
  Stream<List<Message>> getMessagesWithReplies(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('replyTo', isNull: true) // Only parent messages
        .orderBy('timestamp', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final messages = await Future.wait(
            snapshot.docs.map((doc) async {
              final message = Message.fromMap(doc.data());
              // Get reply count for each message
              final replyCount = await _getReplyCount(chatRoomId, message.id);
              return message.copyWith(replyCount: replyCount);
            }),
          );
          return messages;
        });
  }

  /// Get current reply count for a message
  Future<int> _getReplyCount(String chatRoomId, String messageId) async {
    final messageDoc = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId)
        .get();

    if (messageDoc.exists) {
      final data = messageDoc.data()!;
      return data['replyCount'] ?? 0;
    }
    return 0;
  }

  /// Delete a message and all its replies (for moderators)
  Future<void> deleteMessageAndReplies({
    required String chatRoomId,
    required String messageId,
    required String userId, // User requesting deletion
  }) async {
    final batch = _firestore.batch();

    // Delete all replies first
    final repliesSnapshot = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('replyTo', isEqualTo: messageId)
        .get();

    for (final replyDoc in repliesSnapshot.docs) {
      batch.delete(replyDoc.reference);
    }

    // Delete the main message
    final messageRef = _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId);
    batch.delete(messageRef);

    await batch.commit();
  }

  /// Get thread summary for a message (parent + recent replies)
  Future<Map<String, dynamic>> getThreadSummary({
    required String chatRoomId,
    required String parentMessageId,
    int maxReplies = 3,
  }) async {
    final parentMessage = await getMessage(
      chatRoomId: chatRoomId,
      messageId: parentMessageId,
    );

    if (parentMessage == null) {
      throw Exception('Parent message not found');
    }

    // Get recent replies
    final repliesSnapshot = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('replyTo', isEqualTo: parentMessageId)
        .orderBy('timestamp', descending: true)
        .limit(maxReplies)
        .get();

    final recentReplies = repliesSnapshot.docs
        .map((doc) => Message.fromMap(doc.data()))
        .toList();

    return {
      'parentMessage': parentMessage,
      'recentReplies': recentReplies,
      'totalReplies': parentMessage.replyCount,
    };
  }

  void createChatRoomDirectly() async {
    try {
      final firestore = FirebaseFirestore.instance;
      const chatRoomId =
          'direct_MMNPHQwmjHXEJFpSgYUE70OUGcz2_VwKerZe5o3PzNXtMj5j9qXgqWNB3';

      await firestore.collection('chatRooms').doc(chatRoomId).set({
        'id': chatRoomId,
        'name': 'Direct Chat',
        'participants': [
          'MMNPHQwmjHXEJFpSgYUE70OUGcz2',
          'VwKerZe5o3PzNXtMj5j9qXgqWNB3',
        ],
        'createdBy': 'MMNPHQwmjHXEJFpSgYUE70OUGcz2',
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'type': 'direct',
        'isGroup': false,
      });

      print('✅ CHAT ROOM CREATED DIRECTLY: $chatRoomId');
    } catch (e) {
      print('❌ Error: $e');
    }
  }

  /// Mark message as read by specific user
  Future<void> markMessageAsRead({
    required String chatRoomId,
    required String messageId,
    required String userId,
  }) async {
    try {
      final messageRef = _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId);

      final messageDoc = await messageRef.get();
      if (!messageDoc.exists) return;

      final messageData = messageDoc.data()!;
      final readBy = List<String>.from(messageData['readBy'] ?? []);
      final readReceipts = Map<String, dynamic>.from(
        messageData['readReceipts'] ?? {},
      );

      final now = DateTime.now();

      if (!readBy.contains(userId)) {
        readBy.add(userId);
      }

      readReceipts[userId] = now.millisecondsSinceEpoch;

      await messageRef.update({
        'readBy': readBy,
        'readAt': now.millisecondsSinceEpoch,
        'readReceipts': readReceipts,
        'deliveryStatus': 'MessageDeliveryStatus.read',
        'isRead': true,
      });

      print('✅ Message marked as read by user: $userId');
    } catch (e) {
      print('❌ Error marking message as read: $e');
    }
  }

  /// Mark all messages in chat room as read for user
  Future<void> markAllMessagesAsRead({
    required String chatRoomId,
    required String userId,
  }) async {
    try {
      final messagesSnapshot = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .where('timestamp', isLessThan: DateTime.now())
          .get();

      final batch = _firestore.batch();
      final now = DateTime.now();

      for (final doc in messagesSnapshot.docs) {
        final messageData = doc.data();
        final senderId = messageData['senderId'];

        // Only mark messages from others as read
        if (senderId != userId) {
          final readBy = List<String>.from(messageData['readBy'] ?? []);
          final readReceipts = Map<String, dynamic>.from(
            messageData['readReceipts'] ?? {},
          );

          if (!readBy.contains(userId)) {
            readBy.add(userId);
            readReceipts[userId] = now.millisecondsSinceEpoch;

            final messageRef = _firestore
                .collection('chatRooms')
                .doc(chatRoomId)
                .collection('messages')
                .doc(doc.id);

            final updates = {
              'readBy': readBy,
              'readReceipts': readReceipts,
              'isRead': true,
              'deliveryStatus': 'MessageDeliveryStatus.read',
            };

            // Only set readAt if this is the first read
            if (messageData['readAt'] == null) {
              updates['readAt'] = now.millisecondsSinceEpoch;
            }

            batch.update(messageRef, updates);
          }
        }
      }

      await batch.commit();
      print('✅ All messages marked as read for user: $userId');
    } catch (e) {
      print('❌ Error marking all messages as read: $e');
    }
  }

  /// Update message delivery status
  Future<void> updateMessageDeliveryStatus({
    required String chatRoomId,
    required String messageId,
    required String newStatus, // Example: 'MessageDeliveryStatus.delivered'
  }) async {
    try {
      final messageRef = _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId);

      await messageRef.update({'deliveryStatus': newStatus});

      print('✅ Message status updated to: $newStatus');
    } catch (e) {
      print('❌ Error updating message status: $e');
    }
  }

  Future<void> restoreChatRoom(String chatRoomId, String userId) async {
    try {
      print('🔄 Restoring chat room: $chatRoomId for user: $userId');

      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'archivedBy': FieldValue.arrayRemove([userId]),
        'deletedBy': FieldValue.arrayRemove([userId]),
        'participants': FieldValue.arrayUnion([userId]),
      });

      print('✅ Chat room restored successfully for user: $userId');
    } catch (e) {
      print('❌ Error restoring chat room: $e');
      throw Exception('Failed to restore chat room: $e');
    }
  }

  Stream<List<ChatRoom>> getUserChatRooms(String userId) {
    return _firestore
        .collection('chatRooms')
        .where('participants', arrayContains: userId)
        .orderBy('lastMessageTimestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) {
                try {
                  final data = doc.data();
                  final chatRoom = ChatRoom.fromMap(data);

                  // Filter out chat rooms that user has archived or deleted
                  if (chatRoom.isArchivedBy(userId) ||
                      chatRoom.isDeletedBy(userId)) {
                    return null;
                  }

                  return chatRoom;
                } catch (e) {
                  print('❌ Error parsing chat room ${doc.id}: $e');
                  return null;
                }
              })
              .where((chatRoom) => chatRoom != null)
              .cast<ChatRoom>()
              .toList();
        });
  }
  // ========== MESSAGE STATUS METHODS ==========

  /// Update message delivery status
  Future<void> updateMessageStatus({
    required String chatRoomId,
    required String messageId,
    required MessageDeliveryStatus status,
    String? userId, // For delivered/read status
  }) async {
    try {
      final updates = <String, dynamic>{
        'deliveryStatus': status.name,
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      if (userId != null) {
        if (status == MessageDeliveryStatus.delivered) {
          updates['deliveredTo'] = FieldValue.arrayUnion([userId]);
        } else if (status == MessageDeliveryStatus.read) {
          updates['readReceipts.$userId'] =
              DateTime.now().millisecondsSinceEpoch;
          updates['isRead'] = true;
          updates['readAt'] = FieldValue.serverTimestamp();
        }
      }

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update(updates);

      print('✅ Message status updated to: $status');
    } catch (e) {
      print('❌ Error updating message status: $e');
    }
  }

  /// Mark message as read by user
  Future<void> markAsRead({
    required String chatRoomId,
    required String messageId,
    required String userId,
  }) async {
    await updateMessageStatus(
      chatRoomId: chatRoomId,
      messageId: messageId,
      status: MessageDeliveryStatus.read,
      userId: userId,
    );
  }

  /// Listen for message status changes
  Stream<Message> watchMessageStatus({
    required String chatRoomId,
    required String messageId,
  }) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId)
        .snapshots()
        .map((doc) => Message.fromMap(doc.data()!));
  }

  /// Get delivery statistics for a message
  Future<Map<String, dynamic>> getMessageDeliveryStats({
    required String chatRoomId,
    required String messageId,
  }) async {
    final doc = await _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId)
        .get();

    if (!doc.exists) return {};

    final data = doc.data()!;
    return {
      'deliveredTo': List<String>.from(data['deliveredTo'] ?? []),
      'readBy': Map<String, dynamic>.from(data['readReceipts'] ?? {}),
      'status': data['deliveryStatus'],
      'totalRecipients': List<String>.from(data['participants'] ?? []).length,
    };
  }
  // ========== ADVANCED SEARCH METHODS ==========

  /// Advanced search with multiple filters
  Stream<List<Message>> advancedSearch({
    required String userId,
    String? query,
    String? senderId,
    MessageType? messageType,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? chatRoomIds,
    bool includeReplies = true,
    int limit = 100,
  }) {
    // ✅ FIXED: collectionGroup returns Query, not CollectionReference
    Query searchQuery = _firestore
        .collectionGroup('messages')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    // Apply filters
    if (query != null && query.isNotEmpty) {
      searchQuery = searchQuery
          .where('content', isGreaterThanOrEqualTo: query)
          .where('content', isLessThanOrEqualTo: query + '\uf8ff');
    }

    if (senderId != null) {
      searchQuery = searchQuery.where('senderId', isEqualTo: senderId);
    }

    if (messageType != null) {
      searchQuery = searchQuery.where('type', isEqualTo: messageType.name);
    }

    if (startDate != null) {
      searchQuery = searchQuery.where(
        'timestamp',
        isGreaterThanOrEqualTo: startDate,
      );
    }

    if (endDate != null) {
      searchQuery = searchQuery.where(
        'timestamp',
        isLessThanOrEqualTo: endDate,
      );
    }

    if (!includeReplies) {
      searchQuery = searchQuery.where('replyTo', isNull: true);
    }

    return searchQuery.snapshots().asyncMap((snapshot) async {
      final List<Message> results = [];

      for (final doc in snapshot.docs) {
        try {
          final message = Message.fromMap(doc.data() as Map<String, dynamic>);

          // Check if user has access to this chat room
          final chatRoomDoc = await _firestore
              .collection('chatRooms')
              .doc(message.chatId)
              .get();

          if (chatRoomDoc.exists) {
            final participants = List<String>.from(
              chatRoomDoc.data()!['participants'] ?? [],
            );
            if (participants.contains(userId)) {
              results.add(message);
            }
          }
        } catch (e) {
          print('Error parsing search result: $e');
        }
      }

      return results;
    });
  }

  /// Search by file type (images, documents, etc.)
  Stream<List<Message>> searchFilesByType({
    required String userId,
    required MessageType fileType,
    int limit = 50,
  }) {
    return advancedSearch(userId: userId, messageType: fileType, limit: limit);
  }

  /// Get search suggestions
  Future<List<String>> getSearchSuggestions(
    String userId,
    String partialQuery,
  ) async {
    final results = await advancedSearch(
      userId: userId,
      query: partialQuery,
      limit: 10,
    ).first;

    final suggestions = <String>{};

    for (final message in results) {
      final words = message.content.split(' ');
      for (final word in words) {
        if (word.toLowerCase().startsWith(partialQuery.toLowerCase()) &&
            word.length > partialQuery.length) {
          suggestions.add(word);
        }
      }
    }

    return suggestions.toList();
  }

  /// Dispose method to clean up resources
  void dispose() {
    // Your existing dispose logic if any
  }
}
