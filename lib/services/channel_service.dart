import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chat_room_model.dart';

class ChannelService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ========== DEPARTMENT CHANNEL METHODS ==========

  /// Create a new department channel with enhanced features
  Future<ChatRoom> createDepartmentChannel({
    required String name,
    required String description,
    required String department,
    required List<String> initialMembers,
    String? channelImage,
    bool isPrivate = false,
    bool allowInvites = true,
    bool adminOnlyPosts = false,
    List<String> tags = const [],
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception('User not authenticated');

    final channelId = _firestore.collection('departmentChannels').doc().id;

    final channel = ChatRoom(
      id: channelId,
      name: name,
      description: description,
      participants: [...initialMembers, currentUser.uid],
      isGroup: true,
      adminId: currentUser.uid,
      lastMessage: 'Channel created by ${currentUser.displayName ?? 'Admin'}',
      lastMessageTime: DateTime.now(),
      groupImage: channelImage,
      createdAt: DateTime.now(),
      pinnedMessages: [],
      settings: {
        'type': 'department',
        'department': department,
        'isPrivate': isPrivate,
        'createdBy': currentUser.uid,
        'createdByName': currentUser.displayName,
        'memberCount': initialMembers.length + 1,
        'allowInvites': allowInvites,
        'adminOnlyPosts': adminOnlyPosts,
        'tags': tags,
        'lastActivity': DateTime.now().millisecondsSinceEpoch,
      },
      // Enhanced channel features
      roomType: ChatRoomType.channel,
      managers: [currentUser.uid],
      tags: tags,
      isPrivate: isPrivate,
      memberLimit: 1000,
      permissions: {
        'canPost': !adminOnlyPosts,
        'canInvite': allowInvites,
        'canPinMessages': false,
        'canDeleteMessages': false,
      },
      updatedAt: DateTime.now(),
    );

    await _firestore
        .collection('departmentChannels')
        .doc(channelId)
        .set(channel.toMap());

    // Also create in chatRooms for unified messaging
    await _firestore.collection('chatRooms').doc(channelId).set({
      ...channel.toMap(),
      'type': 'channel',
    });

    print('✅ Department channel created: $name');
    return channel;
  }

  /// Get all department channels for a user with enhanced filtering
  Stream<List<ChatRoom>> getDepartmentChannels(String userId) {
    return _firestore
        .collection('departmentChannels')
        .where('participants', arrayContains: userId)
        .orderBy('settings.lastActivity', descending: true)
        .snapshots()
        .handleError((error) {
          print('❌ Error loading department channels: $error');
          return Stream.value([]);
        })
        .map((snapshot) {
          final channels = <ChatRoom>[];
          for (final doc in snapshot.docs) {
            try {
              final channel = ChatRoom.fromMap(doc.data());
              channels.add(channel);
            } catch (e) {
              print('❌ Error parsing channel ${doc.id}: $e');
            }
          }
          print('✅ Loaded ${channels.length} department channels');
          return channels;
        });
  }

  /// Get public department channels for browsing with categories
  Stream<List<ChatRoom>> getPublicDepartmentChannels({String? department}) {
    Query query = _firestore
        .collection('departmentChannels')
        .where('settings.isPrivate', isEqualTo: false)
        .orderBy('settings.memberCount', descending: true);

    if (department != null && department.isNotEmpty) {
      query = query.where('settings.department', isEqualTo: department);
    }

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => ChatRoom.fromMap(doc.data() as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Join a department channel with permission checks
  Future<void> joinDepartmentChannel({
    required String channelId,
    required String userId,
    required String userName,
  }) async {
    final channelRef = _firestore
        .collection('departmentChannels')
        .doc(channelId);
    final channelDoc = await channelRef.get();

    if (!channelDoc.exists) {
      throw Exception('Channel not found');
    }

    final channel = ChatRoom.fromMap(channelDoc.data()!);

    // Check if channel is private and requires invitation
    if (channel.isPrivate && !channel.canUserJoin(userId)) {
      throw Exception(
        'This is a private channel. You need an invitation to join.',
      );
    }

    // Check member limit
    if (channel.isAtMemberLimit()) {
      throw Exception('Channel has reached member limit');
    }

    await channelRef.update({
      'participants': FieldValue.arrayUnion([userId]),
      'settings.memberCount': FieldValue.increment(1),
      'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
    });

    // Send welcome message
    await _sendSystemMessage(
      channelId: channelId,
      content: '$userName joined the channel',
    );

    print('✅ User $userName joined channel: ${channel.name}');
  }

  Future<void> updateChannelInfo({
    required String channelId,
    required String name,
    required String description,
    required String department,
    String? channelImage,
  }) async {
    // Prevent multiple simultaneous updates
    if (_isUpdating) return;
    _isUpdating = true;

    try {
      print('🔄 Updating channel info: $channelId');

      final updates = {
        'name': name,
        'description': description,
        'settings.department': department,
        'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
      };

      if (channelImage != null) {
        updates['groupImage'] = channelImage;
      }

      await _firestore
          .collection('departmentChannels')
          .doc(channelId)
          .update(updates);

      // Also update in chatRooms collection
      await _firestore.collection('chatRooms').doc(channelId).update(updates);

      print('✅ Channel updated successfully: $channelId');
    } catch (e) {
      print('❌ Error updating channel: $e');
      rethrow;
    } finally {
      _isUpdating = false;
    }
  }

  bool _isUpdating = false;

  /// Leave a department channel
  Future<void> leaveDepartmentChannel({
    required String channelId,
    required String userId,
    required String userName,
  }) async {
    final channelRef = _firestore
        .collection('departmentChannels')
        .doc(channelId);

    await channelRef.update({
      'participants': FieldValue.arrayRemove([userId]),
      'settings.memberCount': FieldValue.increment(-1),
      'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
    });

    // Remove from managers if user was a manager
    await channelRef.update({
      'managers': FieldValue.arrayRemove([userId]),
    });

    // Send leave message
    await _sendSystemMessage(
      channelId: channelId,
      content: '$userName left the channel',
    );

    print('✅ User $userName left channel: $channelId');
  }

  Stream<List<ChatRoom>> getDiscoverableChannels({
    String? department,
    List<String>? tags,
    int minMembers = 0,
    int maxMembers = 10000,
  }) {
    Query query = _firestore
        .collection('departmentChannels')
        .where('settings.isPrivate', isEqualTo: false)
        .where('settings.memberCount', isGreaterThanOrEqualTo: minMembers)
        .where('settings.memberCount', isLessThanOrEqualTo: maxMembers)
        .orderBy('settings.memberCount', descending: true);

    if (department != null && department.isNotEmpty) {
      query = query.where('settings.department', isEqualTo: department);
    }

    return query.snapshots().map((snapshot) {
      List<ChatRoom> channels = snapshot.docs
          .map((doc) => ChatRoom.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Filter by tags if provided
      if (tags != null && tags.isNotEmpty) {
        channels = channels
            .where(
              (channel) =>
                  channel.tags?.any((tag) => tags.contains(tag)) == true,
            )
            .toList();
      }

      return channels;
    });
  }

  /// Search channels with advanced filters
  Stream<List<ChatRoom>> searchChannels({
    required String query,
    String? department,
    bool? isPrivate,
    int limit = 20,
  }) {
    Query searchQuery = _firestore
        .collection('departmentChannels')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: query + '\uf8ff')
        .orderBy('name')
        .limit(limit);

    if (department != null) {
      searchQuery = searchQuery.where(
        'settings.department',
        isEqualTo: department,
      );
    }

    if (isPrivate != null) {
      searchQuery = searchQuery.where(
        'settings.isPrivate',
        isEqualTo: isPrivate,
      );
    }

    return searchQuery.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => ChatRoom.fromMap(doc.data() as Map<String, dynamic>))
          .toList(),
    );
  }

  // ========== CHANNEL MANAGEMENT ==========
  /// Delete channel (admin only)
  Future<void> deleteChannel(String channelId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception('User not authenticated');

    // Check if user is admin
    final channelDoc = await _firestore
        .collection('departmentChannels')
        .doc(channelId)
        .get();

    if (!channelDoc.exists) {
      throw Exception('Channel not found');
    }

    final channel = ChatRoom.fromMap(channelDoc.data() as Map<String, dynamic>);

    if (channel.adminId != currentUser.uid) {
      throw Exception('Only channel admin can delete the channel');
    }

    // Delete from departmentChannels collection
    await _firestore.collection('departmentChannels').doc(channelId).delete();

    // Delete from chatRooms collection
    await _firestore.collection('chatRooms').doc(channelId).delete();

    // Delete all messages in the channel
    final messagesSnapshot = await _firestore
        .collection('chatRooms')
        .doc(channelId)
        .collection('messages')
        .get();

    final batch = _firestore.batch();
    for (final doc in messagesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    print('✅ Channel deleted: $channelId');
  }

  Future<void> addChannelManager({
    required String channelId,
    required String userId,
    required String userName,
  }) async {
    await _firestore.collection('departmentChannels').doc(channelId).update({
      'managers': FieldValue.arrayUnion([userId]),
      'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
    });

    await _sendSystemMessage(
      channelId: channelId,
      content: '$userName was promoted to manager',
    );
  }

  /// Remove manager from channel
  Future<void> removeChannelManager({
    required String channelId,
    required String userId,
    required String userName,
  }) async {
    await _firestore.collection('departmentChannels').doc(channelId).update({
      'managers': FieldValue.arrayRemove([userId]),
      'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
    });

    await _sendSystemMessage(
      channelId: channelId,
      content: '$userName was demoted from manager',
    );
  }

  /// Invite user to private channel
  Future<void> inviteToChannel({
    required String channelId,
    required String userId,
    required String invitedBy,
  }) async {
    await _firestore.collection('departmentChannels').doc(channelId).update({
      'invitedUsers': FieldValue.arrayUnion([userId]),
      'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
    });

    // Create invitation notification
    await _firestore
        .collection('userNotifications')
        .doc(userId)
        .collection('invitations')
        .doc(channelId)
        .set({
          'channelId': channelId,
          'invitedBy': invitedBy,
          'invitedAt': DateTime.now().millisecondsSinceEpoch,
          'status': 'pending',
        });
  }

  Future<void> addUserToChannel({
    required String channelId,
    required String userId,
    required String userName,
  }) async {
    try {
      // 1. Add to participants list
      await _firestore.collection('chatRooms').doc(channelId).update({
        'participants': FieldValue.arrayUnion([userId]),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // 2. ADD THIS: Set user role in channel members collection
      await _firestore
          .collection('chatRooms')
          .doc(channelId)
          .collection('members')
          .doc(userId)
          .set({
            'userId': userId,
            'userName': userName,
            'role': 'member', // This fixes the permission issue
            'joinedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      print('✅ User $userName added to channel $channelId with member role');
    } catch (e) {
      print('❌ Error adding user to channel: $e');
      rethrow;
    }
  }
  // ========== CHANNEL ANALYTICS & INSIGHTS ==========

  /// Get channel statistics
  Future<Map<String, dynamic>> getChannelStats(String channelId) async {
    final channelDoc = await _firestore
        .collection('departmentChannels')
        .doc(channelId)
        .get();

    if (!channelDoc.exists) {
      throw Exception('Channel not found');
    }

    final channel = ChatRoom.fromMap(channelDoc.data()!);

    // Get message count
    final messagesCount = await _firestore
        .collection('chatRooms')
        .doc(channelId)
        .collection('messages')
        .count()
        .get();

    // Get active members (users who sent messages in last 30 days)
    final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));
    final activeMembersQuery = await _firestore
        .collection('chatRooms')
        .doc(channelId)
        .collection('messages')
        .where('timestamp', isGreaterThan: thirtyDaysAgo)
        .get();

    final activeMembers = activeMembersQuery.docs
        .map((doc) => doc.data()['senderId'] as String?)
        .where((id) => id != null)
        .cast<String>()
        .toSet()
        .length;

    return {
      'memberCount': channel.participants.length,
      'messageCount': messagesCount.count,
      'activeMembers': activeMembers,
      'createdAt': channel.createdAt,
      'isPrivate': channel.isPrivate,
      'department': channel.settings?['department'],
      'activityLevel': _calculateActivityLevel(
        activeMembers,
        channel.participants.length,
      ),
    };
  }

  /// Get channel activity trends
  Stream<Map<String, dynamic>> getChannelActivity(String channelId) {
    return _firestore
        .collection('channelAnalytics')
        .doc(channelId)
        .snapshots()
        .map((snapshot) => snapshot.data() ?? {});
  }

  // ========== PROJECT TEAM METHODS ==========

  /// Create a new project team (similar to createDepartmentChannel)
  Future<ChatRoom> createProjectTeam({
    required String name,
    required String description,
    required String createdBy,
    required List<String> members,
    String? projectImage,
    DateTime? deadline,
    List<String> tags = const [],
  }) async {
    final projectId = _firestore.collection('chatRooms').doc().id;

    final project = ChatRoom(
      id: projectId,
      name: name,
      description: description,
      participants: [...members, createdBy],
      isGroup: true,
      adminId: createdBy,
      lastMessage: 'Project team created',
      lastMessageTime: DateTime.now(),
      groupImage: projectImage,
      createdAt: DateTime.now(),
      pinnedMessages: [],
      settings: {
        'type': 'project',
        'createdBy': createdBy,
        'memberCount': members.length + 1,
        'tags': tags,
        'status': 'active',
        'lastActivity': DateTime.now().millisecondsSinceEpoch,
        'deadline': deadline?.millisecondsSinceEpoch,
      },
      roomType: ChatRoomType.team,
      managers: [createdBy],
      tags: tags,
      isPrivate: false,
      memberLimit: 500,
      permissions: {
        'canPost': true,
        'canInvite': true,
        'canPinMessages': false,
        'canDeleteMessages': false,
      },
      updatedAt: DateTime.now(),
    );

    await _firestore.collection('chatRooms').doc(projectId).set({
      ...project.toMap(),
      'isProjectTeam': true, // This identifies it as a project
    });

    // Add all members to the project
    for (final memberId in [...members, createdBy]) {
      await addUserToChannel(
        channelId: projectId,
        userId: memberId,
        userName: 'User', // You might want to fetch actual names
      );
    }

    print('✅ Project team created: $name');
    return project;
  }

  /// Get all project teams for a user - WORKING VERSION
  Stream<List<ChatRoom>> getProjectTeams(String userId) {
    print('🚀 Loading project teams for user: $userId');

    return _firestore
        .collection('chatRooms')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          final teams = <ChatRoom>[];
          for (final doc in snapshot.docs) {
            try {
              final data = doc.data();
              print(
                '🔍 Checking document: ${data['name']} - isProjectTeam: ${data['isProjectTeam']}',
              );

              // Check if it's a project team
              if (data['isProjectTeam'] == true) {
                final team = ChatRoom.fromMap(data);
                teams.add(team);
                print('✅ Added project: ${team.name}');
              }
            } catch (e) {
              print('❌ Error parsing document: $e');
            }
          }
          print('🎯 Total projects found: ${teams.length}');
          return teams;
        })
        .handleError((error) {
          print('❌ Error loading projects: $error');
          return <ChatRoom>[];
        });
  }

  // Add to your ChannelService class
  Future<void> updateProjectInfo({
    required String projectId,
    required String name,
    required String description,
    DateTime? deadline,
    String? projectImage,
  }) async {
    // Implementation similar to updateChannelInfo but for projects
  }

  Future<void> deleteProject(String projectId) async {
    // Implementation for deleting projects
  }

  /// Update project team status
  Future<void> updateProjectTeamStatus({
    required String teamId,
    required String status,
  }) async {
    await _firestore.collection('projectTeams').doc(teamId).update({
      'settings.status': status,
      'status': status,
      'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
    });

    // Also update in chatRooms
    await _firestore.collection('chatRooms').doc(teamId).update({
      'settings.status': status,
      'status': status,
    });
  }

  // ========== HELPER METHODS ==========

  Future<void> _sendSystemMessage({
    required String channelId,
    required String content,
  }) async {
    try {
      await _firestore
          .collection('chatRooms')
          .doc(channelId)
          .collection('messages')
          .add({
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'senderId': 'system',
            'senderName': 'System',
            'content': content,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'type': 'system',
            'isSystemMessage': true,
            'chatId': channelId,
          });

      // Update last message in channel
      await _firestore.collection('departmentChannels').doc(channelId).update({
        'lastMessage': content,
        'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
        'settings.lastActivity': DateTime.now().millisecondsSinceEpoch,
      });

      await _firestore.collection('chatRooms').doc(channelId).update({
        'lastMessage': content,
        'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (e) {
      print('❌ Error sending system message: $e');
    }
  }

  String _calculateActivityLevel(int activeMembers, int totalMembers) {
    final ratio = activeMembers / totalMembers;
    if (ratio > 0.7) return 'high';
    if (ratio > 0.3) return 'medium';
    return 'low';
  }

  /// Get user's role in channel
  Future<String> getUserRoleInChannel({
    required String channelId,
    required String userId,
  }) async {
    final channelDoc = await _firestore
        .collection('departmentChannels')
        .doc(channelId)
        .get();

    if (!channelDoc.exists) return 'non_member';

    final channel = ChatRoom.fromMap(channelDoc.data()!);

    if (channel.adminId == userId) return 'admin';
    if (channel.managers?.contains(userId) == true) return 'manager';
    if (channel.participants.contains(userId)) return 'member';

    return 'non_member';
  }

  Future<bool> _canUserSendMessage(String chatRoomId, String userId) async {
    try {
      final chatRoomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (!chatRoomDoc.exists) {
        return false;
      }

      final chatRoomData = chatRoomDoc.data()!;
      final participants = chatRoomData['participants'] as List<dynamic>? ?? [];

      // Convert to List<String> and check if user is in participants
      final participantIds = participants.map((id) => id.toString()).toList();

      print('🔍 Permission check for chat room: $chatRoomId');
      print('🔍 User ID: $userId');
      print('🔍 Participants: $participantIds');
      print('🔍 User in participants: ${participantIds.contains(userId)}');

      return participantIds.contains(userId);
    } catch (e) {
      print('❌ Error checking message permissions: $e');
      return false;
    }
  }

  Future<bool> canUserPerformAction({
    required String channelId,
    required String userId,
    required String action, // 'post', 'invite', 'manage', 'delete'
  }) async {
    final role = await getUserRoleInChannel(
      channelId: channelId,
      userId: userId,
    );

    switch (action) {
      case 'post':
        return role != 'non_member';
      case 'invite':
        return role == 'admin' || role == 'manager';
      case 'manage':
        return role == 'admin' || role == 'manager';
      case 'delete':
        return role == 'admin';
      default:
        return false;
    }
  }
}
