import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:enterprise_communication_pro/enums/mention_enums.dart';

import 'mention_user_model.dart';

class MentionModel {
  final String id;
  final String messageId;
  final String channelId;
  final String channelName;
  final MentionUserModel sender;
  final List<MentionUserModel> mentionedUsers;
  final String messagePreview;
  final String? fullMessage;
  final MentionType type;
  final MentionContext context;
  final bool isRead;
  final bool isUrgent;
  final DateTime timestamp;
  final DateTime? readAt;
  final Map<String, dynamic>? metadata;
  final List<MentionAction> availableActions;
  final MentionStatus status;

  const MentionModel({
    required this.id,
    required this.messageId,
    required this.channelId,
    required this.channelName,
    required this.sender,
    required this.mentionedUsers,
    required this.messagePreview,
    this.fullMessage,
    required this.type,
    required this.context,
    this.isRead = false,
    this.isUrgent = false,
    required this.timestamp,
    this.readAt,
    this.metadata,
    this.availableActions = const [],
    this.status = MentionStatus.active,
  });

  // Convert JSON to MentionModel
  factory MentionModel.fromJson(Map<String, dynamic> json) {
    return MentionModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      messageId:
          json['messageId'] as String? ?? json['message_id'] as String? ?? '',
      channelId:
          json['channelId'] as String? ?? json['channel_id'] as String? ?? '',
      channelName:
          json['channelName'] as String? ??
          json['channel_name'] as String? ??
          'General',
      sender: MentionUserModel.fromJson(
        Map<String, dynamic>.from(
          json['sender'] as Map? ?? json['from'] as Map? ?? {},
        ),
      ),
      mentionedUsers: _parseMentionedUsers(
        json['mentionedUsers'] ?? json['mentions'],
      ),
      messagePreview:
          json['messagePreview'] as String? ??
          json['preview'] as String? ??
          json['snippet'] as String? ??
          'No preview available',
      fullMessage: json['fullMessage'] as String? ?? json['content'] as String?,
      type: _parseMentionType(json['type'] as String?),
      context: _parseMentionContext(json['context'] as String?),
      isRead: json['isRead'] as bool? ?? json['read'] as bool? ?? false,
      isUrgent: json['isUrgent'] as bool? ?? json['urgent'] as bool? ?? false,

      // FIXED: Handle Firebase Timestamp properly
      timestamp: _convertToDateTime(json['timestamp'] ?? json['createdAt']),

      // FIXED: Handle readAt timestamp
      readAt: _convertToDateTime(json['readAt']),

      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : null,
      availableActions: _parseAvailableActions(
        json['availableActions'] ?? json['actions'],
      ),
      status: _parseMentionStatus(json['status'] as String?),
    );
  }

  // ADD THIS HELPER METHOD to your MentionModel class
  static DateTime _convertToDateTime(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();

    if (timestamp is Timestamp) {
      return timestamp.toDate(); // Convert Firebase Timestamp to DateTime
    } else if (timestamp is String) {
      return DateTime.parse(timestamp); // Parse string timestamp
    } else if (timestamp is DateTime) {
      return timestamp; // Already DateTime
    } else {
      return DateTime.now(); // Fallback
    }
  }

  // Convert MentionModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'messageId': messageId,
      'channelId': channelId,
      'channelName': channelName,
      'sender': sender.toJson(),
      'mentionedUsers': mentionedUsers.map((user) => user.toJson()).toList(),
      'messagePreview': messagePreview,
      if (fullMessage != null) 'fullMessage': fullMessage,
      'type': _mentionTypeToString(type),
      'context': _mentionContextToString(context),
      'isRead': isRead,
      'isUrgent': isUrgent,
      'timestamp': timestamp.toIso8601String(),
      if (readAt != null) 'readAt': readAt!.toIso8601String(),
      if (metadata != null) 'metadata': metadata,
      'availableActions': availableActions
          .map((action) => _mentionActionToString(action))
          .toList(),
      'status': _mentionStatusToString(status),
    };
  }

  String getProperMessagePreview(String currentUserId) {
    final isSender = sender.id == currentUserId;
    final isMentioned = mentionedUsers.any((user) => user.id == currentUserId);

    // Use fullMessage OR build from raw data, NOT messagePreview
    final messageText = fullMessage ?? _buildMessageFromRawData();

    if (isSender) {
      // Current user is sender: "You mentioned @username: message"
      if (mentionedUsers.isEmpty) {
        return 'You: $messageText';
      } else if (mentionedUsers.length == 1) {
        return 'You mentioned @${mentionedUsers.first.name}: $messageText';
      } else {
        final mentionedNames = mentionedUsers
            .map((user) => '@${user.name}')
            .join(', ');
        return 'You mentioned $mentionedNames: $messageText';
      }
    } else if (isMentioned) {
      // Current user is mentioned: "@sender mentioned you: message"
      return '@${sender.name} mentioned you: $messageText';
    } else {
      // Other cases
      return '@${sender.name} mentioned in $channelName: $messageText';
    }
  }

  String _buildMessageFromRawData() {
    // If you have access to raw message data, use it here
    // Otherwise fall back to a generic message
    return "View message";
  }

  // Create a copy with updated values
  MentionModel copyWith({
    String? id,
    String? messageId,
    String? channelId,
    String? channelName,
    MentionUserModel? sender,
    List<MentionUserModel>? mentionedUsers,
    String? messagePreview,
    String? fullMessage,
    MentionType? type,
    MentionContext? context,
    bool? isRead,
    bool? isUrgent,
    DateTime? timestamp,
    DateTime? readAt,
    Map<String, dynamic>? metadata,
    List<MentionAction>? availableActions,
    MentionStatus? status,
  }) {
    return MentionModel(
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      channelId: channelId ?? this.channelId,
      channelName: channelName ?? this.channelName,
      sender: sender ?? this.sender,
      mentionedUsers: mentionedUsers ?? this.mentionedUsers,
      messagePreview: messagePreview ?? this.messagePreview,
      fullMessage: fullMessage ?? this.fullMessage,
      type: type ?? this.type,
      context: context ?? this.context,
      isRead: isRead ?? this.isRead,
      isUrgent: isUrgent ?? this.isUrgent,
      timestamp: timestamp ?? this.timestamp,
      readAt: readAt ?? this.readAt,
      metadata: metadata ?? this.metadata,
      availableActions: availableActions ?? this.availableActions,
      status: status ?? this.status,
    );
  }

  // Helper method to parse mentioned users
  static List<MentionUserModel> _parseMentionedUsers(dynamic usersData) {
    if (usersData == null) return [];

    if (usersData is List) {
      return usersData.map((userJson) {
        return MentionUserModel.fromJson(
          Map<String, dynamic>.from(userJson as Map),
        );
      }).toList();
    }

    return [];
  }

  // Helper method to parse mention type
  static MentionType _parseMentionType(String? type) {
    switch (type?.toLowerCase()) {
      case 'direct':
        return MentionType.direct;
      case 'channel':
        return MentionType.channel;
      case 'group':
        return MentionType.group;
      case 'reply':
        return MentionType.reply;
      case 'thread':
        return MentionType.thread;
      case 'announcement':
        return MentionType.announcement;
      case 'system':
        return MentionType.system;
      default:
        return MentionType.direct;
    }
  }

  // Helper method to parse mention context
  static MentionContext _parseMentionContext(String? context) {
    switch (context?.toLowerCase()) {
      case 'message':
        return MentionContext.message;
      case 'comment':
        return MentionContext.comment;
      case 'task':
        return MentionContext.task;
      case 'document':
        return MentionContext.document;
      case 'meeting':
        return MentionContext.meeting;
      case 'announcement':
        return MentionContext.announcement;
      case 'poll':
        return MentionContext.poll;
      default:
        return MentionContext.message;
    }
  }

  // Helper method to parse available actions
  static List<MentionAction> _parseAvailableActions(dynamic actionsData) {
    if (actionsData == null)
      return [MentionAction.reply, MentionAction.markRead];

    final actions = <MentionAction>[];
    if (actionsData is List) {
      for (final action in actionsData) {
        final actionStr = action.toString().toLowerCase();
        switch (actionStr) {
          case 'reply':
            actions.add(MentionAction.reply);
            break;
          case 'markread':
            actions.add(MentionAction.markRead);
            break;
          case 'delete':
            actions.add(MentionAction.delete);
            break;
          case 'react':
            actions.add(MentionAction.react);
            break;
          case 'share':
            actions.add(MentionAction.share);
            break;
          case 'pin':
            actions.add(MentionAction.pin);
            break;
        }
      }
    }

    return actions.isNotEmpty
        ? actions
        : [MentionAction.reply, MentionAction.markRead];
  }

  // Helper method to parse mention status
  static MentionStatus _parseMentionStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'active':
        return MentionStatus.active;
      case 'archived':
        return MentionStatus.archived;
      case 'deleted':
        return MentionStatus.deleted;
      case 'muted':
        return MentionStatus.muted;
      default:
        return MentionStatus.active;
    }
  }

  // Convert enum to string for JSON
  static String _mentionTypeToString(MentionType type) {
    switch (type) {
      case MentionType.direct:
        return 'direct';
      case MentionType.channel:
        return 'channel';
      case MentionType.group:
        return 'group';
      case MentionType.reply:
        return 'reply';
      case MentionType.thread:
        return 'thread';
      case MentionType.announcement:
        return 'announcement';
      case MentionType.system:
        return 'system';
    }
  }

  static String _mentionContextToString(MentionContext context) {
    switch (context) {
      case MentionContext.message:
        return 'message';
      case MentionContext.comment:
        return 'comment';
      case MentionContext.task:
        return 'task';
      case MentionContext.document:
        return 'document';
      case MentionContext.meeting:
        return 'meeting';
      case MentionContext.announcement:
        return 'announcement';
      case MentionContext.poll:
        return 'poll';
      case MentionContext.post:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  static String _mentionActionToString(MentionAction action) {
    switch (action) {
      case MentionAction.reply:
        return 'reply';
      case MentionAction.markRead:
        return 'markRead';
      case MentionAction.delete:
        return 'delete';
      case MentionAction.react:
        return 'react';
      case MentionAction.share:
        return 'share';
      case MentionAction.pin:
        return 'pin';
      case MentionAction.like:
        // TODO: Handle this case.
        throw UnimplementedError();
      case MentionAction.markUnread:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  static String _mentionStatusToString(MentionStatus status) {
    switch (status) {
      case MentionStatus.active:
        return 'active';
      case MentionStatus.archived:
        return 'archived';
      case MentionStatus.deleted:
        return 'deleted';
      case MentionStatus.muted:
        return 'muted';
      case MentionStatus.resolved:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  // Utility methods
  bool get isDirectMention => type == MentionType.direct;
  bool get isChannelMention => type == MentionType.channel;
  bool get isGroupMention => type == MentionType.group;

  bool get canReply => availableActions.contains(MentionAction.reply);
  bool get canMarkRead => availableActions.contains(MentionAction.markRead);
  bool get canDelete => availableActions.contains(MentionAction.delete);

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }

  String get displayType {
    switch (type) {
      case MentionType.direct:
        return 'Direct Mention';
      case MentionType.channel:
        return 'Channel Mention';
      case MentionType.group:
        return 'Group Mention';
      case MentionType.reply:
        return 'Reply';
      case MentionType.thread:
        return 'Thread';
      case MentionType.announcement:
        return 'Announcement';
      case MentionType.system:
        return 'System';
    }
  }

  // Get mentioned users excluding current user (if needed)
  List<MentionUserModel> get otherMentionedUsers {
    // In real implementation, you'd filter out current user
    return mentionedUsers;
  }

  // Mark as read
  MentionModel markAsRead() {
    return copyWith(isRead: true, readAt: DateTime.now());
  }

  // Mark as unread
  MentionModel markAsUnread() {
    return copyWith(isRead: false, readAt: null);
  }

  // Equality check
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionModel &&
        other.id == id &&
        other.messageId == messageId &&
        other.isRead == isRead;
  }

  @override
  int get hashCode {
    return id.hashCode ^ messageId.hashCode ^ isRead.hashCode;
  }

  // String representation
  @override
  String toString() {
    return 'MentionModel(id: $id, sender: ${sender.name}, preview: $messagePreview, isRead: $isRead, type: $type)';
  }

  // Empty mention factory
  factory MentionModel.empty() {
    return MentionModel(
      id: '',
      messageId: '',
      channelId: '',
      channelName: 'General',
      sender: MentionUserModel.empty(),
      mentionedUsers: [],
      messagePreview: 'No mention available',
      type: MentionType.direct,
      context: MentionContext.message,
      isRead: true,
      timestamp: DateTime.now(),
    );
  }

  // Check if mention is empty
  bool get isEmpty => id.isEmpty;

  // Check if mention is not empty
  bool get isNotEmpty => id.isNotEmpty;

  // Create a sample mention for testing
  factory MentionModel.sample({
    String? id,
    MentionUserModel? sender,
    String? message,
    bool isRead = false,
    bool isUrgent = false,
    MentionType type = MentionType.direct,
  }) {
    return MentionModel(
      id: id ?? 'mention_${DateTime.now().millisecondsSinceEpoch}',
      messageId: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      channelId: 'channel_1',
      channelName: 'General',
      sender:
          sender ??
          MentionUserModel.minimal(
            id: 'user_1',
            name: 'John Doe',
            avatarUrl: 'https://example.com/avatar.jpg',
          ),
      mentionedUsers: [],
      messagePreview: message ?? 'This is a sample mention message',
      type: type,
      context: MentionContext.message,
      isRead: isRead,
      isUrgent: isUrgent,
      timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
    );
  }
}

// Extension for context display
extension MentionContextExtension on MentionContext {
  String get displayName {
    switch (this) {
      case MentionContext.message:
        return 'Message';
      case MentionContext.comment:
        return 'Comment';
      case MentionContext.task:
        return 'Task';
      case MentionContext.document:
        return 'Document';
      case MentionContext.meeting:
        return 'Meeting';
      case MentionContext.announcement:
        return 'Announcement';
      case MentionContext.poll:
        return 'Poll';
      case MentionContext.post:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  String get icon {
    switch (this) {
      case MentionContext.message:
        return '💬';
      case MentionContext.comment:
        return '💭';
      case MentionContext.task:
        return '✅';
      case MentionContext.document:
        return '📄';
      case MentionContext.meeting:
        return '📅';
      case MentionContext.announcement:
        return '📢';
      case MentionContext.poll:
        return '📊';
      case MentionContext.post:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }
}

extension MentionTypeExtension on MentionType {
  String get displayName {
    switch (this) {
      case MentionType.direct:
        return 'Direct Mention';
      case MentionType.channel:
        return 'Channel Mention';
      case MentionType.group:
        return 'Group Mention';
      case MentionType.reply:
        return 'Reply';
      case MentionType.thread:
        return 'Thread';
      case MentionType.announcement:
        return 'Announcement';
      case MentionType.system:
        return 'System';
    }
  }

  String get icon {
    switch (this) {
      case MentionType.direct:
        return '👤';
      case MentionType.channel:
        return '📢';
      case MentionType.group:
        return '👥';
      case MentionType.reply:
        return '↩️';
      case MentionType.thread:
        return '🧵';
      case MentionType.announcement:
        return '📣';
      case MentionType.system:
        return '⚙️';
    }
  }
}
