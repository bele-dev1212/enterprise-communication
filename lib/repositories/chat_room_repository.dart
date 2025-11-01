// lib/repositories/chat_room_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_room_model.dart';

class ChatRoomRepository {
  final FirebaseFirestore _firestore;

  ChatRoomRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<ChatRoom?> getChatRoomById(String chatRoomId) async {
    try {
      final doc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();
      if (doc.exists) {
        return ChatRoom.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting chat room by ID: $e');
      return null;
    }
  }

  Future<List<ChatRoom>> getChatRoomsByIds(List<String> chatRoomIds) async {
    try {
      if (chatRoomIds.isEmpty) return [];

      final chatRooms = <ChatRoom>[];
      for (final chatRoomId in chatRoomIds) {
        final chatRoom = await getChatRoomById(chatRoomId);
        if (chatRoom != null) {
          chatRooms.add(chatRoom);
        }
      }
      return chatRooms;
    } catch (e) {
      print('Error getting chat rooms by IDs: $e');
      return [];
    }
  }

  Stream<ChatRoom?> getChatRoomStream(String chatRoomId) {
    return _firestore.collection('chatRooms').doc(chatRoomId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists) {
        return ChatRoom.fromMap(snapshot.data()!);
      }
      return null;
    });
  }

  Future<void> updateChatRoom(ChatRoom chatRoom) async {
    try {
      await _firestore
          .collection('chatRooms')
          .doc(chatRoom.id)
          .update(chatRoom.toMap());
    } catch (e) {
      print('Error updating chat room: $e');
      rethrow;
    }
  }

  Future<void> createChatRoom(ChatRoom chatRoom) async {
    try {
      await _firestore
          .collection('chatRooms')
          .doc(chatRoom.id)
          .set(chatRoom.toMap());
    } catch (e) {
      print('Error creating chat room: $e');
      rethrow;
    }
  }

  Stream<List<ChatRoom>> getUserChatRooms(String userId) {
    return _firestore
        .collection('chatRooms')
        .where('members', arrayContains: userId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => ChatRoom.fromMap(doc.data())).toList(),
        );
  }
}
