class AdminAction {
  final String id;
  final String adminId;
  final String adminName;
  final String action;
  final String? targetUserId;
  final String? targetUserName;
  final String? targetType;
  final String? targetId;
  final String description;
  final DateTime timestamp;
  final String? ipAddress;

  AdminAction({
    required this.id,
    required this.adminId,
    required this.adminName,
    required this.action,
    this.targetUserId,
    this.targetUserName,
    this.targetType,
    this.targetId,
    required this.description,
    required this.timestamp,
    this.ipAddress,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'adminId': adminId,
      'adminName': adminName,
      'action': action,
      'targetUserId': targetUserId,
      'targetUserName': targetUserName,
      'targetType': targetType,
      'targetId': targetId,
      'description': description,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'ipAddress': ipAddress,
    };
  }

  factory AdminAction.fromMap(Map<String, dynamic> map) {
    return AdminAction(
      id: map['id'],
      adminId: map['adminId'],
      adminName: map['adminName'],
      action: map['action'],
      targetUserId: map['targetUserId'],
      targetUserName: map['targetUserName'],
      targetType: map['targetType'],
      targetId: map['targetId'],
      description: map['description'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      ipAddress: map['ipAddress'],
    );
  }

  String get actionDisplayText {
    switch (action) {
      case 'user_suspended':
        return 'User Suspended';
      case 'user_unsuspended':
        return 'User Unsuspended';
      case 'user_deleted':
        return 'User Deleted';
      case 'chatroom_deleted':
        return 'Chat Room Deleted';
      case 'chatroom_archived':
        return 'Chat Room Archived';
      case 'chatroom_unarchived':
        return 'Chat Room Unarchived';
      case 'message_deleted':
        return 'Message Deleted';
      default:
        return action;
    }
  }

  String get targetDisplayText {
    if (targetUserName != null) return targetUserName!;
    if (targetType != null) return '$targetType: $targetId';
    if (targetUserId != null) return 'User: $targetUserId';
    return 'System';
  }
}

class PlatformStats {
  final int totalUsers;
  final int totalChatRooms;
  final int totalMessages;
  final int activeToday;
  final int newThisWeek;

  PlatformStats({
    required this.totalUsers,
    required this.totalChatRooms,
    required this.totalMessages,
    required this.activeToday,
    required this.newThisWeek,
  });

  double get growthRate {
    if (newThisWeek == 0) return 0.0;
    return (newThisWeek / totalUsers) * 100;
  }
}

class ReportedMessage {
  final String id;
  final String messageId;
  final String chatRoomId;
  final String reportedBy;
  final String reportReason;
  final DateTime reportDate;
  final String messagePreview;
  final String senderId;
  final bool isResolved;
  final String? resolvedBy;
  final DateTime? resolvedAt;

  ReportedMessage({
    required this.id,
    required this.messageId,
    required this.chatRoomId,
    required this.reportedBy,
    required this.reportReason,
    required this.reportDate,
    required this.messagePreview,
    required this.senderId,
    this.isResolved = false,
    this.resolvedBy,
    this.resolvedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'messageId': messageId,
      'chatRoomId': chatRoomId,
      'reportedBy': reportedBy,
      'reportReason': reportReason,
      'reportDate': reportDate.millisecondsSinceEpoch,
      'messagePreview': messagePreview,
      'senderId': senderId,
      'isResolved': isResolved,
      'resolvedBy': resolvedBy,
      'resolvedAt': resolvedAt?.millisecondsSinceEpoch,
    };
  }

  factory ReportedMessage.fromMap(Map<String, dynamic> map) {
    return ReportedMessage(
      id: map['id'],
      messageId: map['messageId'],
      chatRoomId: map['chatRoomId'],
      reportedBy: map['reportedBy'],
      reportReason: map['reportReason'],
      reportDate: DateTime.fromMillisecondsSinceEpoch(map['reportDate']),
      messagePreview: map['messagePreview'],
      senderId: map['senderId'],
      isResolved: map['isResolved'] ?? false,
      resolvedBy: map['resolvedBy'],
      resolvedAt: map['resolvedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['resolvedAt'])
          : null,
    );
  }
}
