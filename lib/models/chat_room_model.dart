import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoom {
  final String id;
  final String name;
  final String? description;
  final List<String> participants;
  final bool isGroup;
  final String? adminId;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final String? groupImage;
  final DateTime? createdAt;
  final List<String>? pinnedMessages;
  final Map<String, dynamic>? settings;
  final int unreadCount;
  final bool muted;
  DateTime? projectDeadline;
  String projectStatus;
  // New fields for Department Channels & Project Teams
  final ChatRoomType? roomType;
  final String? departmentId;
  final String? projectId;
  final List<String>? managers;
  final List<String>? tags;
  final DateTime? deadline;
  final String? status; // active, archived, completed
  final bool isPrivate;
  final int memberLimit;
  final List<String>? invitedUsers;
  final Map<String, dynamic>? permissions;
  final List<String>? archivedBy;
  final DateTime? archivedAt;
  final List<String>? deletedBy;
  final DateTime? deletedAt;
  final List<String>? pinnedBy;
  final DateTime? pinnedAt;
  final List<String>? mutedBy;
  final DateTime? mutedAt;
  // 🔒 NEW SECURE CHAT FEATURES
  final SecuritySettings securitySettings;
  final ModerationSettings moderationSettings;
  final Map<String, MemberRole>? memberRoles;
  final List<String> bannedUsers;
  final DateTime? lastModeratedAt;

  ChatRoom({
    required this.id,
    required this.name,
    this.archivedBy,
    this.archivedAt,
    this.deletedBy,
    this.deletedAt,
    this.description,
    this.projectDeadline,
    this.projectStatus = 'Planning',
    required this.participants,
    this.isGroup = false,
    this.adminId,
    this.lastMessage,
    required this.lastMessageTime,
    this.groupImage,
    required this.createdAt,
    this.pinnedMessages,
    this.settings,
    this.unreadCount = 0,
    this.muted = false,
    this.pinnedBy,
    this.pinnedAt,
    this.mutedBy,
    this.mutedAt,
    // New parameters with defaults
    this.roomType,
    this.departmentId,
    this.projectId,
    this.managers,
    this.tags,
    this.deadline,
    this.status = 'active',
    this.isPrivate = false,
    this.memberLimit = 1000,
    this.invitedUsers,
    this.permissions,

    // 🔒 NEW SECURITY FIELDS
    SecuritySettings? securitySettings,
    ModerationSettings? moderationSettings,
    Map<String, MemberRole>? memberRoles,
    List<String>? bannedUsers,
    this.lastModeratedAt,
    required DateTime updatedAt,
  }) : securitySettings = securitySettings ?? SecuritySettings(),
       moderationSettings = moderationSettings ?? ModerationSettings(),
       memberRoles = memberRoles ?? {},
       bannedUsers = bannedUsers ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'participants': participants,
      'isGroup': isGroup,
      'adminId': adminId,
      'lastMessage': lastMessage,
      'archivedBy': archivedBy,
      'pinnedBy': pinnedBy,
      'pinnedAt': pinnedAt != null ? Timestamp.fromDate(pinnedAt!) : null,
      'mutedBy': mutedBy,
      'mutedAt': mutedAt != null ? Timestamp.fromDate(mutedAt!) : null,
      'archivedAt': archivedAt != null ? Timestamp.fromDate(archivedAt!) : null,
      'deletedBy': deletedBy,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'lastMessageTime': lastMessageTime != null
          ? Timestamp.fromDate(lastMessageTime!)
          : null,
      'groupImage': groupImage,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'pinnedMessages': pinnedMessages,
      'settings': settings,
      'unreadCount': unreadCount,
      'muted': muted,
      'roomType': roomType?.toString().split('.').last,
      'departmentId': departmentId,
      'projectId': projectId,
      'managers': managers,
      'tags': tags,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'status': status,
      'isPrivate': isPrivate,
      'memberLimit': memberLimit,
      'invitedUsers': invitedUsers,
      'permissions': permissions,
      'securitySettings': securitySettings.toMap(),
      'moderationSettings': moderationSettings.toMap(),
      'memberRoles': _memberRolesToMap(memberRoles ?? {}),
      'bannedUsers': bannedUsers,
      'lastModeratedAt': lastModeratedAt != null
          ? Timestamp.fromDate(lastModeratedAt!)
          : null,
    };
  }

  Map<String, dynamic> _memberRolesToMap(Map<String, MemberRole> roles) {
    final map = <String, dynamic>{};
    roles.forEach((userId, role) {
      map[userId] = role.toMap();
    });
    return map;
  }

  bool isPinnedBy(String userId) {
    return pinnedBy?.contains(userId) ?? false;
  }

  bool isMutedBy(String userId) {
    return mutedBy?.contains(userId) ?? false;
  }

  bool isArchivedBy(String userId) {
    return archivedBy?.contains(userId) ?? false;
  }

  bool isDeletedBy(String userId) {
    return deletedBy?.contains(userId) ?? false;
  }

  bool get isPinned => pinnedBy?.isNotEmpty ?? false;
  bool get isMuted => mutedBy?.isNotEmpty ?? false;
  bool get isArchived => archivedBy?.isNotEmpty ?? false;
  bool get isDeleted => deletedBy?.isNotEmpty ?? false;

  DateTime? get lastPinnedAt => pinnedAt;
  DateTime? get lastMutedAt => mutedAt;
  DateTime? get lastArchivedAt => archivedAt;
  DateTime? get lastDeletedAt => deletedAt;

  // Get the pin/mute status for display
  String get pinStatus {
    if (isPinned) {
      return 'Pinned ${_formatTimeAgo(pinnedAt)}';
    }
    return 'Not pinned';
  }

  String get muteStatus {
    if (isMuted) {
      return 'Muted ${_formatTimeAgo(mutedAt)}';
    }
    return 'Notifications on';
  }

  String _formatTimeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return 'on ${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  factory ChatRoom.fromMap(Map<String, dynamic> map) {
    // Helper function to convert any timestamp to DateTime
    DateTime? _parseTimestamp(dynamic timestamp) {
      if (timestamp == null) return null;

      if (timestamp is Timestamp) {
        return timestamp.toDate();
      } else if (timestamp is int) {
        return DateTime.fromMillisecondsSinceEpoch(timestamp);
      } else if (timestamp is String) {
        return DateTime.tryParse(timestamp);
      }
      return null;
    }

    return ChatRoom(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Unknown Chat',
      description: map['description'],
      participants: List<String>.from(map['participants'] ?? []),
      isGroup: map['isGroup'] ?? false,
      adminId: map['adminId'],
      lastMessage: map['lastMessage'],
      archivedBy: List<String>.from(map['archivedBy'] ?? []),
      archivedAt: _parseTimestamp(map['archivedAt']),
      deletedBy: List<String>.from(map['deletedBy'] ?? []),
      deletedAt: _parseTimestamp(map['deletedAt']),
      pinnedBy: List<String>.from(map['pinnedBy'] ?? []),
      pinnedAt: _parseTimestamp(map['pinnedAt']),
      mutedBy: List<String>.from(map['mutedBy'] ?? []),
      mutedAt: _parseTimestamp(map['mutedAt']),
      lastMessageTime:
          _parseTimestamp(map['lastMessageTime']) ?? DateTime.now(),
      groupImage: map['groupImage'],
      createdAt: _parseTimestamp(map['createdAt']) ?? DateTime.now(),
      pinnedMessages: List<String>.from(map['pinnedMessages'] ?? []),
      settings: Map<String, dynamic>.from(map['settings'] ?? {}),
      unreadCount: map['unreadCount'] ?? 0,
      muted: map['muted'] ?? false,
      roomType: _parseChatRoomType(map['roomType']),
      departmentId: map['departmentId'],
      projectId: map['projectId'],
      managers: List<String>.from(map['managers'] ?? []),
      tags: List<String>.from(map['tags'] ?? []),
      deadline: _parseTimestamp(map['deadline']),
      status: map['status'] ?? 'active',
      isPrivate: map['isPrivate'] ?? false,
      memberLimit: map['memberLimit'] ?? 1000,
      invitedUsers: List<String>.from(map['invitedUsers'] ?? []),
      permissions: Map<String, dynamic>.from(map['permissions'] ?? {}),
      securitySettings: map['securitySettings'] != null
          ? SecuritySettings.fromMap(
              Map<String, dynamic>.from(map['securitySettings']),
            )
          : SecuritySettings(),
      moderationSettings: map['moderationSettings'] != null
          ? ModerationSettings.fromMap(
              Map<String, dynamic>.from(map['moderationSettings']),
            )
          : ModerationSettings(),
      memberRoles: _parseMemberRoles(map['memberRoles']),
      bannedUsers: List<String>.from(map['bannedUsers'] ?? []),
      lastModeratedAt: _parseTimestamp(map['lastModeratedAt']),
      updatedAt: DateTime.now(),
    );
  }

  static Map<String, MemberRole> _parseMemberRoles(dynamic rolesData) {
    if (rolesData == null) return {};
    try {
      final map = Map<String, dynamic>.from(rolesData);
      final memberRoles = <String, MemberRole>{};
      map.forEach((userId, roleData) {
        if (roleData is Map<String, dynamic>) {
          memberRoles[userId] = MemberRole.fromMap(roleData);
        }
      });
      return memberRoles;
    } catch (e) {
      print('Error parsing member roles: $e');
      return {};
    }
  }

  static ChatRoomType? _parseChatRoomType(String? typeString) {
    if (typeString == null) return ChatRoomType.direct;

    switch (typeString.toLowerCase()) {
      case 'direct':
        return ChatRoomType.direct;
      case 'group':
        return ChatRoomType.group;
      case 'channel':
        return ChatRoomType.channel;
      case 'team':
        return ChatRoomType.team;
      case 'chatroontype.direct':
        return ChatRoomType.direct;
      case 'chatroontype.group':
        return ChatRoomType.group;
      case 'chatroontype.channel':
        return ChatRoomType.channel;
      case 'chatroontype.team':
        return ChatRoomType.team;
      default:
        return ChatRoomType.direct;
    }
  }

  ChatRoom copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? participants,
    bool? isGroup,
    String? adminId,
    String? lastMessage,
    DateTime? lastMessageTime,
    String? groupImage,
    DateTime? createdAt,
    List<String>? pinnedMessages,
    Map<String, dynamic>? settings,
    int? unreadCount,
    bool? muted,
    ChatRoomType? roomType,
    String? departmentId,
    String? projectId,
    List<String>? managers,
    List<String>? tags,
    DateTime? deadline,
    String? status,
    bool? isPrivate,
    int? memberLimit,
    List<String>? invitedUsers,
    Map<String, dynamic>? permissions,
    SecuritySettings? securitySettings,
    ModerationSettings? moderationSettings,
    Map<String, MemberRole>? memberRoles,
    List<String>? bannedUsers,
    DateTime? lastModeratedAt,

    // ✅ ADD THESE MISSING FIELDS FOR PIN/MUTE FUNCTIONALITY
    List<String>? pinnedBy,
    DateTime? pinnedAt,
    List<String>? mutedBy,
    DateTime? mutedAt,
    List<String>? archivedBy,
    DateTime? archivedAt,
    List<String>? deletedBy,
    DateTime? deletedAt,
  }) {
    return ChatRoom(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      participants: participants ?? this.participants,
      isGroup: isGroup ?? this.isGroup,
      adminId: adminId ?? this.adminId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      groupImage: groupImage ?? this.groupImage,
      createdAt: createdAt ?? this.createdAt,
      pinnedMessages: pinnedMessages ?? this.pinnedMessages,
      settings: settings ?? this.settings,
      unreadCount: unreadCount ?? this.unreadCount,
      muted: muted ?? this.muted,
      roomType: roomType ?? this.roomType,
      departmentId: departmentId ?? this.departmentId,
      projectId: projectId ?? this.projectId,
      managers: managers ?? this.managers,
      tags: tags ?? this.tags,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      isPrivate: isPrivate ?? this.isPrivate,
      memberLimit: memberLimit ?? this.memberLimit,
      invitedUsers: invitedUsers ?? this.invitedUsers,
      permissions: permissions ?? this.permissions,
      securitySettings: securitySettings ?? this.securitySettings,
      moderationSettings: moderationSettings ?? this.moderationSettings,
      memberRoles: memberRoles ?? this.memberRoles,
      bannedUsers: bannedUsers ?? this.bannedUsers,
      lastModeratedAt: lastModeratedAt ?? this.lastModeratedAt,

      // ✅ ADD THESE MISSING FIELDS
      pinnedBy: pinnedBy ?? this.pinnedBy,
      pinnedAt: pinnedAt ?? this.pinnedAt,
      mutedBy: mutedBy ?? this.mutedBy,
      mutedAt: mutedAt ?? this.mutedAt,
      archivedBy: archivedBy ?? this.archivedBy,
      archivedAt: archivedAt ?? this.archivedAt,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedAt: deletedAt ?? this.deletedAt,

      updatedAt: DateTime.now(),
    );
  }

  // ========== ENHANCED HELPER METHODS ==========

  bool isUserParticipant(String userId) {
    return participants.contains(userId);
  }

  bool isUserAdmin(String userId) {
    return adminId == userId;
  }

  int get participantCount => participants.length;

  String get displayName {
    if (!isGroup) {
      return name;
    }
    return name;
  }

  bool get isDepartmentChannel => roomType == ChatRoomType.channel;

  bool get isProjectTeam => roomType == ChatRoomType.team;

  bool get isDirectMessage => roomType == ChatRoomType.direct;

  bool get isRegularGroup => roomType == ChatRoomType.group;

  bool isUserManager(String userId) {
    return managers?.contains(userId) ?? false;
  }

  bool canUserJoin(String userId) {
    if (!isPrivate) return true;
    return invitedUsers?.contains(userId) ?? false;
  }

  bool isAtMemberLimit() {
    return participants.length >= memberLimit;
  }

  bool isActive() {
    return status == 'active';
  }

  bool isCompleted() {
    return status == 'completed';
  }

  bool isOverdue() {
    if (deadline == null) return false;
    return deadline!.isBefore(DateTime.now());
  }

  int get daysUntilDeadline {
    if (deadline == null) return -1;
    final now = DateTime.now();
    return deadline!.difference(now).inDays;
  }

  String get deadlineStatus {
    if (deadline == null) return 'No deadline';
    if (isOverdue()) return 'Overdue';
    final days = daysUntilDeadline;
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return 'Due in $days days';
  }

  List<String> get allAdmins {
    final admins = <String>[];
    if (adminId != null) admins.add(adminId!);
    if (managers != null) admins.addAll(managers!);
    return admins.toSet().toList();
  }

  bool canUserPost(String userId) {
    if (permissions?['adminOnlyPosts'] == true) {
      return allAdmins.contains(userId);
    }
    return true;
  }

  bool canUserInvite(String userId) {
    if (permissions?['adminOnlyInvites'] == true) {
      return allAdmins.contains(userId);
    }
    return true;
  }

  // ========== PROJECT TEAM SPECIFIC METHODS ==========

  bool get hasDeadline => deadline != null;

  bool get isProjectActive => isActive() && !isOverdue();

  // ========== DEPARTMENT CHANNEL SPECIFIC METHODS ==========

  bool get isPublicChannel => !isPrivate;

  String get channelType => isPrivate ? 'Private Channel' : 'Public Channel';

  bool get requiresApproval => permissions?['requiresApproval'] ?? false;

  // ========== PERMISSION METHODS ==========

  bool canUserDeleteMessages(String userId) {
    return allAdmins.contains(userId) ||
        permissions?['allowMembersDelete'] == true;
  }

  bool canUserPinMessages(String userId) {
    return allAdmins.contains(userId) ||
        permissions?['allowMembersPin'] == true;
  }

  bool canUserManageParticipants(String userId) {
    return allAdmins.contains(userId);
  }

  // ========== DISPLAY METHODS ==========

  String get typeDisplayName {
    switch (roomType) {
      case ChatRoomType.direct:
        return 'Direct Message';
      case ChatRoomType.group:
        return 'Group Chat';
      case ChatRoomType.channel:
        return 'Department Channel';
      case ChatRoomType.team:
        return 'Project Team';
      default:
        return 'Direct Message';
    }
  }

  IconData get typeIcon {
    switch (roomType) {
      case ChatRoomType.direct:
        return Icons.person;
      case ChatRoomType.group:
        return Icons.group;
      case ChatRoomType.channel:
        return Icons.business_center;
      case ChatRoomType.team:
        return Icons.assignment;
      default:
        return Icons.person;
    }
  }

  Color get typeColor {
    switch (roomType) {
      case ChatRoomType.direct:
        return Colors.blue;
      case ChatRoomType.group:
        return Colors.green;
      case ChatRoomType.channel:
        return Colors.orange;
      case ChatRoomType.team:
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }

  // ========== VALIDATION METHODS ==========

  bool isValidForCreation() {
    if (name.isEmpty) return false;
    if (participants.isEmpty) return false;
    if (isDepartmentChannel && departmentId == null) return false;
    if (isProjectTeam && projectId == null) return false;
    return true;
  }

  List<String> validate() {
    final errors = <String>[];

    if (name.isEmpty) {
      errors.add('Name is required');
    }

    if (participants.isEmpty) {
      errors.add('At least one participant is required');
    }

    if (isDepartmentChannel && departmentId == null) {
      errors.add('Department ID is required for department channels');
    }

    if (isProjectTeam && projectId == null) {
      errors.add('Project ID is required for project teams');
    }

    if (memberLimit < participants.length) {
      errors.add('Member limit cannot be less than current participant count');
    }

    return errors;
  }

  // 🔒 ========== NEW SECURITY & MODERATION METHODS ==========

  bool get isEncryptionEnabled => securitySettings.enableEndToEndEncryption;
  bool get isScreenshotDetectionEnabled =>
      securitySettings.enableScreenshotDetection;
  bool get areSelfDestructingMessagesEnabled =>
      securitySettings.enableSelfDestructingMessages;
  bool get isMessageRecallEnabled => securitySettings.allowMessageRecall;
  Duration get defaultMessageExpiry => securitySettings.defaultMessageExpiry;
  int get maxRecallTimeMinutes => securitySettings.maxRecallTime;

  bool get areMentionsAllowed => moderationSettings.allowMentions;
  bool get isFileSharingAllowed => moderationSettings.allowFileSharing;
  bool get areExternalLinksAllowed => moderationSettings.allowExternalLinks;
  bool get isMessageApprovalRequired =>
      moderationSettings.requireMessageApproval;
  List<String> get getBlockedWords => moderationSettings.blockedWords;
  List<String> get getModerators => moderationSettings.moderators;

  String getUserRole(String userId) {
    return memberRoles?[userId]?.role ?? 'member';
  }

  List<String> getUserPermissions(String userId) {
    return memberRoles?[userId]?.permissions ?? [];
  }

  bool hasUserPermission(String userId, String permission) {
    final userPermissions = getUserPermissions(userId);
    return userPermissions.contains(permission) ||
        isUserAdmin(userId) ||
        isUserManager(userId);
  }

  bool canUserMention(String userId) {
    return areMentionsAllowed && hasUserPermission(userId, 'mention_users');
  }

  bool canUserShareFiles(String userId) {
    return isFileSharingAllowed && hasUserPermission(userId, 'share_files');
  }

  bool canUserPostLinks(String userId) {
    return areExternalLinksAllowed && hasUserPermission(userId, 'post_links');
  }

  bool canUserModerate(String userId) {
    return isUserAdmin(userId) ||
        isUserManager(userId) ||
        getModerators.contains(userId) ||
        hasUserPermission(userId, 'moderate_chat');
  }

  bool isUserBanned(String userId) {
    return bannedUsers.contains(userId);
  }

  bool canUserRecallMessage(String userId, DateTime messageTimestamp) {
    if (!isMessageRecallEnabled) return false;
    if (!hasUserPermission(userId, 'recall_messages')) return false;

    final timeSinceSent = DateTime.now().difference(messageTimestamp);
    return timeSinceSent.inMinutes <= maxRecallTimeMinutes;
  }

  bool shouldMessageSelfDestruct() {
    return areSelfDestructingMessagesEnabled;
  }

  bool containsBlockedContent(String content) {
    for (final word in getBlockedWords) {
      if (content.toLowerCase().contains(word.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  List<String> extractMentions(String content) {
    final mentionRegex = RegExp(r'@(\w+)');
    final matches = mentionRegex.allMatches(content);
    return matches.map((match) => match.group(1)!).toList();
  }

  bool validateMessageContent(String content, String senderId) {
    if (isUserBanned(senderId)) return false;
    if (containsBlockedContent(content)) return false;
    if (!areMentionsAllowed && extractMentions(content).isNotEmpty)
      return false;
    return true;
  }

  DateTime calculateExpirationTime() {
    return DateTime.now().add(defaultMessageExpiry);
  }

  String get securityLevel {
    int level = 0;
    if (isEncryptionEnabled) level++;
    if (isScreenshotDetectionEnabled) level++;
    if (areSelfDestructingMessagesEnabled) level++;
    if (isMessageRecallEnabled) level++;

    switch (level) {
      case 0:
        return 'Basic';
      case 1:
        return 'Standard';
      case 2:
        return 'Enhanced';
      case 3:
        return 'High';
      case 4:
        return 'Maximum';
      default:
        return 'Basic';
    }
  }

  Color get securityLevelColor {
    switch (securityLevel) {
      case 'Basic':
        return Colors.grey;
      case 'Standard':
        return Colors.blue;
      case 'Enhanced':
        return Colors.green;
      case 'High':
        return Colors.orange;
      case 'Maximum':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

// Types of chat rooms
enum ChatRoomType {
  direct, // 1:1 chat
  group, // Group chat
  channel, // Broadcast channel
  team, // Team workspace
}

// 🔒 SECURITY & MODERATION MODELS

class SecuritySettings {
  final bool enableEndToEndEncryption;
  final bool enableScreenshotDetection;
  final bool enableSelfDestructingMessages;
  final Duration defaultMessageExpiry;
  final bool notifyOnScreenshot;
  final bool allowMessageRecall;
  final int maxRecallTime;

  SecuritySettings({
    this.enableEndToEndEncryption = true,
    this.enableScreenshotDetection = false,
    this.enableSelfDestructingMessages = false,
    this.defaultMessageExpiry = const Duration(hours: 24),
    this.notifyOnScreenshot = true,
    this.allowMessageRecall = true,
    this.maxRecallTime = 10,
  });

  Map<String, dynamic> toMap() {
    return {
      'enableEndToEndEncryption': enableEndToEndEncryption,
      'enableScreenshotDetection': enableScreenshotDetection,
      'enableSelfDestructingMessages': enableSelfDestructingMessages,
      'defaultMessageExpiry': defaultMessageExpiry.inMilliseconds,
      'notifyOnScreenshot': notifyOnScreenshot,
      'allowMessageRecall': allowMessageRecall,
      'maxRecallTime': maxRecallTime,
    };
  }

  factory SecuritySettings.fromMap(Map<String, dynamic> map) {
    return SecuritySettings(
      enableEndToEndEncryption: map['enableEndToEndEncryption'] ?? true,
      enableScreenshotDetection: map['enableScreenshotDetection'] ?? false,
      enableSelfDestructingMessages:
          map['enableSelfDestructingMessages'] ?? false,
      defaultMessageExpiry: Duration(
        milliseconds: map['defaultMessageExpiry'] ?? 86400000,
      ),
      notifyOnScreenshot: map['notifyOnScreenshot'] ?? true,
      allowMessageRecall: map['allowMessageRecall'] ?? true,
      maxRecallTime: map['maxRecallTime'] ?? 10,
    );
  }

  SecuritySettings copyWith({
    bool? enableEndToEndEncryption,
    bool? enableScreenshotDetection,
    bool? enableSelfDestructingMessages,
    Duration? defaultMessageExpiry,
    bool? notifyOnScreenshot,
    bool? allowMessageRecall,
    int? maxRecallTime,
  }) {
    return SecuritySettings(
      enableEndToEndEncryption:
          enableEndToEndEncryption ?? this.enableEndToEndEncryption,
      enableScreenshotDetection:
          enableScreenshotDetection ?? this.enableScreenshotDetection,
      enableSelfDestructingMessages:
          enableSelfDestructingMessages ?? this.enableSelfDestructingMessages,
      defaultMessageExpiry: defaultMessageExpiry ?? this.defaultMessageExpiry,
      notifyOnScreenshot: notifyOnScreenshot ?? this.notifyOnScreenshot,
      allowMessageRecall: allowMessageRecall ?? this.allowMessageRecall,
      maxRecallTime: maxRecallTime ?? this.maxRecallTime,
    );
  }
}

class ModerationSettings {
  final bool allowMentions;
  final bool allowFileSharing;
  final bool allowExternalLinks;
  final List<String> blockedWords;
  final bool requireMessageApproval;
  final List<String> moderators;
  final Map<String, dynamic> memberPermissions;

  ModerationSettings({
    this.allowMentions = true,
    this.allowFileSharing = true,
    this.allowExternalLinks = true,
    this.blockedWords = const [],
    this.requireMessageApproval = false,
    this.moderators = const [],
    this.memberPermissions = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'allowMentions': allowMentions,
      'allowFileSharing': allowFileSharing,
      'allowExternalLinks': allowExternalLinks,
      'blockedWords': blockedWords,
      'requireMessageApproval': requireMessageApproval,
      'moderators': moderators,
      'memberPermissions': memberPermissions,
    };
  }

  factory ModerationSettings.fromMap(Map<String, dynamic> map) {
    return ModerationSettings(
      allowMentions: map['allowMentions'] ?? true,
      allowFileSharing: map['allowFileSharing'] ?? true,
      allowExternalLinks: map['allowExternalLinks'] ?? true,
      blockedWords: List<String>.from(map['blockedWords'] ?? []),
      requireMessageApproval: map['requireMessageApproval'] ?? false,
      moderators: List<String>.from(map['moderators'] ?? []),
      memberPermissions: Map<String, dynamic>.from(
        map['memberPermissions'] ?? {},
      ),
    );
  }
}

class MemberRole {
  final String userId;
  final String role;
  final List<String> permissions;
  final DateTime assignedAt;
  final String assignedBy;

  MemberRole({
    required this.userId,
    required this.role,
    required this.permissions,
    required this.assignedAt,
    required this.assignedBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'role': role,
      'permissions': permissions,
      'assignedAt': assignedAt.millisecondsSinceEpoch,
      'assignedBy': assignedBy,
    };
  }

  factory MemberRole.fromMap(Map<String, dynamic> map) {
    return MemberRole(
      userId: map['userId'],
      role: map['role'] ?? 'member',
      permissions: List<String>.from(map['permissions'] ?? []),
      assignedAt: DateTime.fromMillisecondsSinceEpoch(map['assignedAt'] ?? 0),
      assignedBy: map['assignedBy'] ?? 'system',
    );
  }
}
