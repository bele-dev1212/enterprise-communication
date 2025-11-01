import 'package:enterprise_communication_pro/enums/mention_enums.dart';

import 'mention_user.dart';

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

// Extension for type display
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

class Mention {
  final String id;
  final String messageId;
  final String channelId;
  final String channelName;
  final MentionUser sender;
  final List<MentionUser> mentionedUsers;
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

  const Mention({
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

  // Utility methods
  bool get isDirectMention => type == MentionType.direct;
  bool get isChannelMention => type == MentionType.channel;
  bool get isGroupMention => type == MentionType.group;

  bool get canReply => availableActions.contains(MentionAction.reply);
  bool get canMarkRead => availableActions.contains(MentionAction.markRead);
  bool get canDelete => availableActions.contains(MentionAction.delete);
  bool get canReact => availableActions.contains(MentionAction.react);
  bool get canShare => availableActions.contains(MentionAction.share);
  bool get canPin => availableActions.contains(MentionAction.pin);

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
  List<MentionUser> get otherMentionedUsers {
    // In real implementation, you'd filter out current user
    return mentionedUsers;
  }

  // Check if current user is mentioned
  bool isUserMentioned(String userId) {
    return mentionedUsers.any((user) => user.id == userId);
  }

  // Get the mention reason/context for display
  String get mentionReason {
    switch (type) {
      case MentionType.direct:
        return 'mentioned you';
      case MentionType.channel:
        return 'mentioned everyone in $channelName';
      case MentionType.group:
        return 'mentioned your group';
      case MentionType.reply:
        return 'replied to your message';
      case MentionType.thread:
        return 'mentioned you in a thread';
      case MentionType.announcement:
        return 'tagged you in an announcement';
      case MentionType.system:
        return 'system notification';
    }
  }

  // Create a copy with updated values
  Mention copyWith({
    String? id,
    String? messageId,
    String? channelId,
    String? channelName,
    MentionUser? sender,
    List<MentionUser>? mentionedUsers,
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
    return Mention(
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

  // Mark as read
  Mention markAsRead() {
    return copyWith(isRead: true, readAt: DateTime.now());
  }

  // Mark as unread
  Mention markAsUnread() {
    return copyWith(isRead: false, readAt: null);
  }

  // Add an action
  Mention addAction(MentionAction action) {
    final updatedActions = List<MentionAction>.from(availableActions)
      ..add(action);
    return copyWith(availableActions: updatedActions);
  }

  // Remove an action
  Mention removeAction(MentionAction action) {
    final updatedActions = List<MentionAction>.from(availableActions)
      ..remove(action);
    return copyWith(availableActions: updatedActions);
  }

  // Check if mention is urgent or requires immediate attention
  bool get requiresImmediateAttention {
    return isUrgent && !isRead;
  }

  // Get priority level for sorting
  int get priority {
    if (isUrgent && !isRead) return 3; // High priority
    if (!isRead) return 2; // Medium priority
    if (isUrgent) return 1; // Low priority (urgent but read)
    return 0; // Normal priority
  }

  // Equality check
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Mention &&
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
    return 'Mention(id: $id, sender: ${sender.name}, preview: $messagePreview, isRead: $isRead, type: $type)';
  }

  // Empty mention factory
  factory Mention.empty() {
    return Mention(
      id: '',
      messageId: '',
      channelId: '',
      channelName: 'General',
      sender: MentionUser.empty(),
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
  factory Mention.sample({
    String? id,
    MentionUser? sender,
    String? message,
    bool isRead = false,
    bool isUrgent = false,
    MentionType type = MentionType.direct,
  }) {
    return Mention(
      id: id ?? 'mention_${DateTime.now().millisecondsSinceEpoch}',
      messageId: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      channelId: 'channel_1',
      channelName: 'General',
      sender: sender ?? MentionUser.minimal(id: 'user_1', name: 'John Doe'),
      mentionedUsers: [],
      messagePreview: message ?? 'This is a sample mention message',
      type: type,
      context: MentionContext.message,
      isRead: isRead,
      isUrgent: isUrgent,
      timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
    );
  }

  // Convert to simple map for serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'messageId': messageId,
      'channelId': channelId,
      'channelName': channelName,
      'sender': sender.toMap(),
      'mentionedUsers': mentionedUsers.map((user) => user.toMap()).toList(),
      'messagePreview': messagePreview,
      'fullMessage': fullMessage,
      'type': _mentionTypeToString(type),
      'context': _mentionContextToString(context),
      'isRead': isRead,
      'isUrgent': isUrgent,
      'timestamp': timestamp.toIso8601String(),
      'readAt': readAt?.toIso8601String(),
      'metadata': metadata,
      'availableActions': availableActions.map(_mentionActionToString).toList(),
      'status': _mentionStatusToString(status),
    };
  }

  // Helper methods for enum serialization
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

  Map<String, dynamic> getMessageContextForUser(String currentUserId) {
    final isSender = sender.id == currentUserId;
    final isMentioned = mentionedUsers.any((user) => user.id == currentUserId);

    // DON'T use messagePreview - use fullMessage or a fallback
    final messageContent = fullMessage ?? "View message";

    String prefix;
    String description;

    if (isSender) {
      prefix = 'You';
      if (mentionedUsers.isEmpty) {
        description = 'sent a message';
      } else if (mentionedUsers.length == 1) {
        description = 'mentioned @${mentionedUsers.first.name}';
      } else {
        description = 'mentioned ${mentionedUsers.length} people';
      }
    } else if (isMentioned) {
      prefix = '@${sender.name}';
      description = 'mentioned you';
    } else {
      prefix = '@${sender.name}';
      description = mentionReason.toLowerCase();
    }

    return {
      'prefix': prefix,
      'description': description,
      'message': messageContent,
      'fullDisplay': '$prefix $description: $messageContent',
    };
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
}
