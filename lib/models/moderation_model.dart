// models/moderation_model.dart

class ModerationSettings {
  final bool allowMentions;
  final bool allowFileSharing;
  final bool allowExternalLinks;
  final List<String> blockedWords;
  final bool requireMessageApproval;
  final List<String> moderators;
  final Map<String, dynamic> memberPermissions;
  final bool enableProfanityFilter;
  final bool enableSpamDetection;
  final int maxMessageLength;
  final int rateLimitMessages; // messages per minute
  final bool allowImageSharing;
  final bool allowVideoSharing;
  final bool allowAudioSharing;
  final List<String> allowedFileTypes;
  final int maxFileSizeMB;
  final bool enableLinkPreview;
  final bool allowUserInvites;
  final bool requireAdminApprovalForNewMembers;
  final bool enableReadReceipts;
  final bool enableTypingIndicators;
  final bool allowMessageEditing;
  final bool allowMessageDeletion;
  final Duration messageEditWindow; // Time window for editing messages
  final Duration messageDeleteWindow; // Time window for deleting messages

  ModerationSettings({
    this.allowMentions = true,
    this.allowFileSharing = true,
    this.allowExternalLinks = true,
    this.blockedWords = const [],
    this.requireMessageApproval = false,
    this.moderators = const [],
    this.memberPermissions = const {},
    this.enableProfanityFilter = true,
    this.enableSpamDetection = true,
    this.maxMessageLength = 5000,
    this.rateLimitMessages = 30,
    this.allowImageSharing = true,
    this.allowVideoSharing = true,
    this.allowAudioSharing = true,
    this.allowedFileTypes = const [
      'jpg',
      'jpeg',
      'png',
      'gif',
      'pdf',
      'doc',
      'docx',
      'xls',
      'xlsx',
      'ppt',
      'pptx',
      'mp4',
      'mov',
      'avi',
      'mp3',
      'wav',
      'aac',
      'txt',
      'zip',
      'rar',
    ],
    this.maxFileSizeMB = 100,
    this.enableLinkPreview = true,
    this.allowUserInvites = true,
    this.requireAdminApprovalForNewMembers = false,
    this.enableReadReceipts = true,
    this.enableTypingIndicators = true,
    this.allowMessageEditing = true,
    this.allowMessageDeletion = true,
    this.messageEditWindow = const Duration(minutes: 15),
    this.messageDeleteWindow = const Duration(minutes: 10),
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
      'enableProfanityFilter': enableProfanityFilter,
      'enableSpamDetection': enableSpamDetection,
      'maxMessageLength': maxMessageLength,
      'rateLimitMessages': rateLimitMessages,
      'allowImageSharing': allowImageSharing,
      'allowVideoSharing': allowVideoSharing,
      'allowAudioSharing': allowAudioSharing,
      'allowedFileTypes': allowedFileTypes,
      'maxFileSizeMB': maxFileSizeMB,
      'enableLinkPreview': enableLinkPreview,
      'allowUserInvites': allowUserInvites,
      'requireAdminApprovalForNewMembers': requireAdminApprovalForNewMembers,
      'enableReadReceipts': enableReadReceipts,
      'enableTypingIndicators': enableTypingIndicators,
      'allowMessageEditing': allowMessageEditing,
      'allowMessageDeletion': allowMessageDeletion,
      'messageEditWindow': messageEditWindow.inMilliseconds,
      'messageDeleteWindow': messageDeleteWindow.inMilliseconds,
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
      enableProfanityFilter: map['enableProfanityFilter'] ?? true,
      enableSpamDetection: map['enableSpamDetection'] ?? true,
      maxMessageLength: map['maxMessageLength'] ?? 5000,
      rateLimitMessages: map['rateLimitMessages'] ?? 30,
      allowImageSharing: map['allowImageSharing'] ?? true,
      allowVideoSharing: map['allowVideoSharing'] ?? true,
      allowAudioSharing: map['allowAudioSharing'] ?? true,
      allowedFileTypes: List<String>.from(
        map['allowedFileTypes'] ??
            [
              'jpg',
              'jpeg',
              'png',
              'gif',
              'pdf',
              'doc',
              'docx',
              'xls',
              'xlsx',
              'ppt',
              'pptx',
              'mp4',
              'mov',
              'avi',
              'mp3',
              'wav',
              'aac',
              'txt',
              'zip',
              'rar',
            ],
      ),
      maxFileSizeMB: map['maxFileSizeMB'] ?? 100,
      enableLinkPreview: map['enableLinkPreview'] ?? true,
      allowUserInvites: map['allowUserInvites'] ?? true,
      requireAdminApprovalForNewMembers:
          map['requireAdminApprovalForNewMembers'] ?? false,
      enableReadReceipts: map['enableReadReceipts'] ?? true,
      enableTypingIndicators: map['enableTypingIndicators'] ?? true,
      allowMessageEditing: map['allowMessageEditing'] ?? true,
      allowMessageDeletion: map['allowMessageDeletion'] ?? true,
      messageEditWindow: Duration(
        milliseconds: map['messageEditWindow'] ?? 900000,
      ),
      messageDeleteWindow: Duration(
        milliseconds: map['messageDeleteWindow'] ?? 600000,
      ),
    );
  }

  ModerationSettings copyWith({
    bool? allowMentions,
    bool? allowFileSharing,
    bool? allowExternalLinks,
    List<String>? blockedWords,
    bool? requireMessageApproval,
    List<String>? moderators,
    Map<String, dynamic>? memberPermissions,
    bool? enableProfanityFilter,
    bool? enableSpamDetection,
    int? maxMessageLength,
    int? rateLimitMessages,
    bool? allowImageSharing,
    bool? allowVideoSharing,
    bool? allowAudioSharing,
    List<String>? allowedFileTypes,
    int? maxFileSizeMB,
    bool? enableLinkPreview,
    bool? allowUserInvites,
    bool? requireAdminApprovalForNewMembers,
    bool? enableReadReceipts,
    bool? enableTypingIndicators,
    bool? allowMessageEditing,
    bool? allowMessageDeletion,
    Duration? messageEditWindow,
    Duration? messageDeleteWindow,
  }) {
    return ModerationSettings(
      allowMentions: allowMentions ?? this.allowMentions,
      allowFileSharing: allowFileSharing ?? this.allowFileSharing,
      allowExternalLinks: allowExternalLinks ?? this.allowExternalLinks,
      blockedWords: blockedWords ?? this.blockedWords,
      requireMessageApproval:
          requireMessageApproval ?? this.requireMessageApproval,
      moderators: moderators ?? this.moderators,
      memberPermissions: memberPermissions ?? this.memberPermissions,
      enableProfanityFilter:
          enableProfanityFilter ?? this.enableProfanityFilter,
      enableSpamDetection: enableSpamDetection ?? this.enableSpamDetection,
      maxMessageLength: maxMessageLength ?? this.maxMessageLength,
      rateLimitMessages: rateLimitMessages ?? this.rateLimitMessages,
      allowImageSharing: allowImageSharing ?? this.allowImageSharing,
      allowVideoSharing: allowVideoSharing ?? this.allowVideoSharing,
      allowAudioSharing: allowAudioSharing ?? this.allowAudioSharing,
      allowedFileTypes: allowedFileTypes ?? this.allowedFileTypes,
      maxFileSizeMB: maxFileSizeMB ?? this.maxFileSizeMB,
      enableLinkPreview: enableLinkPreview ?? this.enableLinkPreview,
      allowUserInvites: allowUserInvites ?? this.allowUserInvites,
      requireAdminApprovalForNewMembers:
          requireAdminApprovalForNewMembers ??
          this.requireAdminApprovalForNewMembers,
      enableReadReceipts: enableReadReceipts ?? this.enableReadReceipts,
      enableTypingIndicators:
          enableTypingIndicators ?? this.enableTypingIndicators,
      allowMessageEditing: allowMessageEditing ?? this.allowMessageEditing,
      allowMessageDeletion: allowMessageDeletion ?? this.allowMessageDeletion,
      messageEditWindow: messageEditWindow ?? this.messageEditWindow,
      messageDeleteWindow: messageDeleteWindow ?? this.messageDeleteWindow,
    );
  }

  // Helper methods
  bool isFileTypeAllowed(String fileType) {
    return allowedFileTypes.contains(fileType.toLowerCase());
  }

  bool isFileSizeAllowed(int fileSizeBytes) {
    final maxSizeBytes = maxFileSizeMB * 1024 * 1024;
    return fileSizeBytes <= maxSizeBytes;
  }

  bool containsBlockedContent(String content) {
    if (!enableProfanityFilter) return false;

    final lowerContent = content.toLowerCase();
    for (final word in blockedWords) {
      if (lowerContent.contains(word.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  bool isWithinRateLimit(int messagesSent, Duration timeWindow) {
    final messagesPerMinute = messagesSent / (timeWindow.inMinutes + 1);
    return messagesPerMinute <= rateLimitMessages;
  }

  bool canUserEditMessage(DateTime messageTimestamp) {
    if (!allowMessageEditing) return false;
    final timeSinceSent = DateTime.now().difference(messageTimestamp);
    return timeSinceSent <= messageEditWindow;
  }

  bool canUserDeleteMessage(DateTime messageTimestamp) {
    if (!allowMessageDeletion) return false;
    final timeSinceSent = DateTime.now().difference(messageTimestamp);
    return timeSinceSent <= messageDeleteWindow;
  }

  List<String> validateMessage(
    String content, {
    String? fileType,
    int? fileSize,
  }) {
    final errors = <String>[];

    if (content.length > maxMessageLength) {
      errors.add(
        'Message exceeds maximum length of $maxMessageLength characters',
      );
    }

    if (containsBlockedContent(content)) {
      errors.add('Message contains blocked content');
    }

    if (fileType != null && !isFileTypeAllowed(fileType)) {
      errors.add('File type $fileType is not allowed');
    }

    if (fileSize != null && !isFileSizeAllowed(fileSize)) {
      errors.add(
        'File size exceeds maximum allowed size of ${maxFileSizeMB}MB',
      );
    }

    return errors;
  }
}

class MemberRole {
  final String userId;
  final String role; // 'admin', 'moderator', 'member', 'guest', 'restricted'
  final List<String> permissions;
  final DateTime assignedAt;
  final String assignedBy;
  final DateTime? expiresAt;
  final String? notes;

  MemberRole({
    required this.userId,
    required this.role,
    required this.permissions,
    required this.assignedAt,
    required this.assignedBy,
    this.expiresAt,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'role': role,
      'permissions': permissions,
      'assignedAt': assignedAt.millisecondsSinceEpoch,
      'assignedBy': assignedBy,
      'expiresAt': expiresAt?.millisecondsSinceEpoch,
      'notes': notes,
    };
  }

  factory MemberRole.fromMap(Map<String, dynamic> map) {
    return MemberRole(
      userId: map['userId'],
      role: map['role'],
      permissions: List<String>.from(map['permissions']),
      assignedAt: DateTime.fromMillisecondsSinceEpoch(map['assignedAt']),
      assignedBy: map['assignedBy'],
      expiresAt: map['expiresAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['expiresAt'])
          : null,
      notes: map['notes'],
    );
  }

  MemberRole copyWith({
    String? userId,
    String? role,
    List<String>? permissions,
    DateTime? assignedAt,
    String? assignedBy,
    DateTime? expiresAt,
    String? notes,
  }) {
    return MemberRole(
      userId: userId ?? this.userId,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      assignedAt: assignedAt ?? this.assignedAt,
      assignedBy: assignedBy ?? this.assignedBy,
      expiresAt: expiresAt ?? this.expiresAt,
      notes: notes ?? this.notes,
    );
  }

  // Helper methods
  bool hasPermission(String permission) {
    return permissions.contains(permission);
  }

  bool isExpired() {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  bool canManageUsers() {
    return hasPermission('manage_users') ||
        role == 'admin' ||
        role == 'moderator';
  }

  bool canDeleteMessages() {
    return hasPermission('delete_messages') ||
        role == 'admin' ||
        role == 'moderator';
  }

  bool canPinMessages() {
    return hasPermission('pin_messages') ||
        role == 'admin' ||
        role == 'moderator';
  }

  bool canInviteUsers() {
    return hasPermission('invite_users') ||
        role == 'admin' ||
        role == 'moderator';
  }

  Duration? get remainingDuration {
    if (expiresAt == null) return null;
    final now = DateTime.now();
    if (now.isAfter(expiresAt!)) return Duration.zero;
    return expiresAt!.difference(now);
  }
}

class MentionNotification {
  final String id;
  final String messageId;
  final String chatRoomId;
  final String mentionedUserId;
  final String mentionedByUserId;
  final String mentionedByUserName;
  final String messagePreview;
  final DateTime timestamp;
  final bool isRead;
  final String? chatRoomName;
  final MentionType type;

  MentionNotification({
    required this.id,
    required this.messageId,
    required this.chatRoomId,
    required this.mentionedUserId,
    required this.mentionedByUserId,
    required this.mentionedByUserName,
    required this.messagePreview,
    required this.timestamp,
    this.isRead = false,
    this.chatRoomName,
    this.type = MentionType.direct,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'messageId': messageId,
      'chatRoomId': chatRoomId,
      'mentionedUserId': mentionedUserId,
      'mentionedByUserId': mentionedByUserId,
      'mentionedByUserName': mentionedByUserName,
      'messagePreview': messagePreview,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'isRead': isRead,
      'chatRoomName': chatRoomName,
      'type': type.toString(),
    };
  }

  factory MentionNotification.fromMap(Map<String, dynamic> map) {
    return MentionNotification(
      id: map['id'],
      messageId: map['messageId'],
      chatRoomId: map['chatRoomId'],
      mentionedUserId: map['mentionedUserId'],
      mentionedByUserId: map['mentionedByUserId'],
      mentionedByUserName: map['mentionedByUserName'],
      messagePreview: map['messagePreview'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      isRead: map['isRead'] ?? false,
      chatRoomName: map['chatRoomName'],
      type: _parseMentionType(map['type']),
    );
  }

  static MentionType _parseMentionType(String? typeString) {
    if (typeString == null) return MentionType.direct;

    switch (typeString) {
      case 'MentionType.direct':
        return MentionType.direct;
      case 'MentionType.group':
        return MentionType.group;
      case 'MentionType.channel':
        return MentionType.channel;
      case 'MentionType.everyone':
        return MentionType.everyone;
      default:
        return MentionType.direct;
    }
  }

  MentionNotification copyWith({
    String? id,
    String? messageId,
    String? chatRoomId,
    String? mentionedUserId,
    String? mentionedByUserId,
    String? mentionedByUserName,
    String? messagePreview,
    DateTime? timestamp,
    bool? isRead,
    String? chatRoomName,
    MentionType? type,
  }) {
    return MentionNotification(
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      chatRoomId: chatRoomId ?? this.chatRoomId,
      mentionedUserId: mentionedUserId ?? this.mentionedUserId,
      mentionedByUserId: mentionedByUserId ?? this.mentionedByUserId,
      mentionedByUserName: mentionedByUserName ?? this.mentionedByUserName,
      messagePreview: messagePreview ?? this.messagePreview,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      chatRoomName: chatRoomName ?? this.chatRoomName,
      type: type ?? this.type,
    );
  }

  // Helper methods
  String get displayText {
    switch (type) {
      case MentionType.direct:
        return '$mentionedByUserName mentioned you';
      case MentionType.group:
        return '$mentionedByUserName mentioned you in a group';
      case MentionType.channel:
        return '$mentionedByUserName mentioned you in a channel';
      case MentionType.everyone:
        return '$mentionedByUserName mentioned everyone';
    }
  }

  String get fullMessage {
    return '$displayText: "$messagePreview"';
  }
}

enum MentionType {
  direct, // @username
  group, // @username in group chat
  channel, // @username in channel
  everyone, // @everyone
}

class ModerationAction {
  final String id;
  final String chatRoomId;
  final String targetUserId;
  final String actionByUserId;
  final ModerationActionType actionType;
  final DateTime actionAt;
  final String reason;
  final Duration? duration; // For temporary actions
  final DateTime? expiresAt;
  final Map<String, dynamic> metadata;
  final bool isActive;

  ModerationAction({
    required this.id,
    required this.chatRoomId,
    required this.targetUserId,
    required this.actionByUserId,
    required this.actionType,
    required this.actionAt,
    required this.reason,
    this.duration,
    this.expiresAt,
    this.metadata = const {},
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chatRoomId': chatRoomId,
      'targetUserId': targetUserId,
      'actionByUserId': actionByUserId,
      'actionType': actionType.toString(),
      'actionAt': actionAt.millisecondsSinceEpoch,
      'reason': reason,
      'duration': duration?.inMilliseconds,
      'expiresAt': expiresAt?.millisecondsSinceEpoch,
      'metadata': metadata,
      'isActive': isActive,
    };
  }

  factory ModerationAction.fromMap(Map<String, dynamic> map) {
    return ModerationAction(
      id: map['id'],
      chatRoomId: map['chatRoomId'],
      targetUserId: map['targetUserId'],
      actionByUserId: map['actionByUserId'],
      actionType: _parseActionType(map['actionType']),
      actionAt: DateTime.fromMillisecondsSinceEpoch(map['actionAt']),
      reason: map['reason'],
      duration: map['duration'] != null
          ? Duration(milliseconds: map['duration'])
          : null,
      expiresAt: map['expiresAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['expiresAt'])
          : null,
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
      isActive: map['isActive'] ?? true,
    );
  }

  static ModerationActionType _parseActionType(String? typeString) {
    if (typeString == null) return ModerationActionType.warning;

    switch (typeString) {
      case 'ModerationActionType.warning':
        return ModerationActionType.warning;
      case 'ModerationActionType.mute':
        return ModerationActionType.mute;
      case 'ModerationActionType.kick':
        return ModerationActionType.kick;
      case 'ModerationActionType.ban':
        return ModerationActionType.ban;
      case 'ModerationActionType.restrict':
        return ModerationActionType.restrict;
      case 'ModerationActionType.message_delete':
        return ModerationActionType.message_delete;
      default:
        return ModerationActionType.warning;
    }
  }

  ModerationAction copyWith({
    String? id,
    String? chatRoomId,
    String? targetUserId,
    String? actionByUserId,
    ModerationActionType? actionType,
    DateTime? actionAt,
    String? reason,
    Duration? duration,
    DateTime? expiresAt,
    Map<String, dynamic>? metadata,
    bool? isActive,
  }) {
    return ModerationAction(
      id: id ?? this.id,
      chatRoomId: chatRoomId ?? this.chatRoomId,
      targetUserId: targetUserId ?? this.targetUserId,
      actionByUserId: actionByUserId ?? this.actionByUserId,
      actionType: actionType ?? this.actionType,
      actionAt: actionAt ?? this.actionAt,
      reason: reason ?? this.reason,
      duration: duration ?? this.duration,
      expiresAt: expiresAt ?? this.expiresAt,
      metadata: metadata ?? this.metadata,
      isActive: isActive ?? this.isActive,
    );
  }

  // Helper methods
  bool isExpired() {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  Duration? get remainingDuration {
    if (expiresAt == null) return null;
    final now = DateTime.now();
    if (now.isAfter(expiresAt!)) return Duration.zero;
    return expiresAt!.difference(now);
  }

  String get actionDescription {
    switch (actionType) {
      case ModerationActionType.warning:
        return 'Warning issued';
      case ModerationActionType.mute:
        return 'User muted';
      case ModerationActionType.kick:
        return 'User kicked';
      case ModerationActionType.ban:
        return 'User banned';
      case ModerationActionType.restrict:
        return 'User restricted';
      case ModerationActionType.message_delete:
        return 'Message deleted';
    }
  }

  bool get isTemporary {
    return duration != null || expiresAt != null;
  }
}

enum ModerationActionType {
  warning, // Formal warning
  mute, // Temporary mute
  kick, // Remove from chat
  ban, // Permanent ban
  restrict, // Restrict permissions
  message_delete, // Delete specific message
}

class ChatFilter {
  final String id;
  final String chatRoomId;
  final FilterType type;
  final String pattern;
  final FilterAction action;
  final bool isActive;
  final DateTime createdAt;
  final String createdBy;
  final String? description;
  final bool caseSensitive;
  final bool applyToFiles;
  final bool applyToLinks;

  ChatFilter({
    required this.id,
    required this.chatRoomId,
    required this.type,
    required this.pattern,
    required this.action,
    this.isActive = true,
    required this.createdAt,
    required this.createdBy,
    this.description,
    this.caseSensitive = false,
    this.applyToFiles = false,
    this.applyToLinks = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chatRoomId': chatRoomId,
      'type': type.toString(),
      'pattern': pattern,
      'action': action.toString(),
      'isActive': isActive,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'createdBy': createdBy,
      'description': description,
      'caseSensitive': caseSensitive,
      'applyToFiles': applyToFiles,
      'applyToLinks': applyToLinks,
    };
  }

  factory ChatFilter.fromMap(Map<String, dynamic> map) {
    return ChatFilter(
      id: map['id'],
      chatRoomId: map['chatRoomId'],
      type: _parseFilterType(map['type']),
      pattern: map['pattern'],
      action: _parseFilterAction(map['action']),
      isActive: map['isActive'] ?? true,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt']),
      createdBy: map['createdBy'],
      description: map['description'],
      caseSensitive: map['caseSensitive'] ?? false,
      applyToFiles: map['applyToFiles'] ?? false,
      applyToLinks: map['applyToLinks'] ?? true,
    );
  }

  static FilterType _parseFilterType(String? typeString) {
    if (typeString == null) return FilterType.keyword;

    switch (typeString) {
      case 'FilterType.keyword':
        return FilterType.keyword;
      case 'FilterType.regex':
        return FilterType.regex;
      case 'FilterType.domain':
        return FilterType.domain;
      case 'FilterType.file_type':
        return FilterType.file_type;
      default:
        return FilterType.keyword;
    }
  }

  static FilterAction _parseFilterAction(String? actionString) {
    if (actionString == null) return FilterAction.flag;

    switch (actionString) {
      case 'FilterAction.flag':
        return FilterAction.flag;
      case 'FilterAction.block':
        return FilterAction.block;
      case 'FilterAction.warn':
        return FilterAction.warn;
      case 'FilterAction.replace':
        return FilterAction.replace;
      default:
        return FilterAction.flag;
    }
  }

  ChatFilter copyWith({
    String? id,
    String? chatRoomId,
    FilterType? type,
    String? pattern,
    FilterAction? action,
    bool? isActive,
    DateTime? createdAt,
    String? createdBy,
    String? description,
    bool? caseSensitive,
    bool? applyToFiles,
    bool? applyToLinks,
  }) {
    return ChatFilter(
      id: id ?? this.id,
      chatRoomId: chatRoomId ?? this.chatRoomId,
      type: type ?? this.type,
      pattern: pattern ?? this.pattern,
      action: action ?? this.action,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      description: description ?? this.description,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      applyToFiles: applyToFiles ?? this.applyToFiles,
      applyToLinks: applyToLinks ?? this.applyToLinks,
    );
  }

  // Helper methods
  bool matches(String content) {
    final text = caseSensitive ? content : content.toLowerCase();
    final searchPattern = caseSensitive ? pattern : pattern.toLowerCase();

    switch (type) {
      case FilterType.keyword:
        return text.contains(searchPattern);
      case FilterType.regex:
        try {
          final regex = RegExp(searchPattern);
          return regex.hasMatch(text);
        } catch (e) {
          return false;
        }
      case FilterType.domain:
        final domainRegex = RegExp(r'https?://([^/]+)');
        final match = domainRegex.firstMatch(text);
        if (match != null) {
          final domain = match.group(1);
          return domain?.contains(searchPattern) ?? false;
        }
        return false;
      case FilterType.file_type:
        // This would be applied to file messages, not text content
        return false;
    }
  }

  String get actionDescription {
    switch (action) {
      case FilterAction.flag:
        return 'Flag for review';
      case FilterAction.block:
        return 'Block automatically';
      case FilterAction.warn:
        return 'Warn user';
      case FilterAction.replace:
        return 'Replace content';
    }
  }
}

enum FilterType {
  keyword, // Simple text matching
  regex, // Regular expression
  domain, // URL domain filtering
  file_type, // File type filtering
}

enum FilterAction {
  flag, // Flag for moderator review
  block, // Block message automatically
  warn, // Warn user but allow message
  replace, // Replace matched content
}

class UserRestriction {
  final String userId;
  final String chatRoomId;
  final List<String> restrictedPermissions;
  final DateTime restrictedAt;
  final String restrictedBy;
  final DateTime? expiresAt;
  final String reason;
  final bool isActive;

  UserRestriction({
    required this.userId,
    required this.chatRoomId,
    required this.restrictedPermissions,
    required this.restrictedAt,
    required this.restrictedBy,
    this.expiresAt,
    required this.reason,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'chatRoomId': chatRoomId,
      'restrictedPermissions': restrictedPermissions,
      'restrictedAt': restrictedAt.millisecondsSinceEpoch,
      'restrictedBy': restrictedBy,
      'expiresAt': expiresAt?.millisecondsSinceEpoch,
      'reason': reason,
      'isActive': isActive,
    };
  }

  factory UserRestriction.fromMap(Map<String, dynamic> map) {
    return UserRestriction(
      userId: map['userId'],
      chatRoomId: map['chatRoomId'],
      restrictedPermissions: List<String>.from(map['restrictedPermissions']),
      restrictedAt: DateTime.fromMillisecondsSinceEpoch(map['restrictedAt']),
      restrictedBy: map['restrictedBy'],
      expiresAt: map['expiresAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['expiresAt'])
          : null,
      reason: map['reason'],
      isActive: map['isActive'] ?? true,
    );
  }

  UserRestriction copyWith({
    String? userId,
    String? chatRoomId,
    List<String>? restrictedPermissions,
    DateTime? restrictedAt,
    String? restrictedBy,
    DateTime? expiresAt,
    String? reason,
    bool? isActive,
  }) {
    return UserRestriction(
      userId: userId ?? this.userId,
      chatRoomId: chatRoomId ?? this.chatRoomId,
      restrictedPermissions:
          restrictedPermissions ?? this.restrictedPermissions,
      restrictedAt: restrictedAt ?? this.restrictedAt,
      restrictedBy: restrictedBy ?? this.restrictedBy,
      expiresAt: expiresAt ?? this.expiresAt,
      reason: reason ?? this.reason,
      isActive: isActive ?? this.isActive,
    );
  }

  // Helper methods
  bool isPermissionRestricted(String permission) {
    return restrictedPermissions.contains(permission);
  }

  bool isExpired() {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  Duration? get remainingDuration {
    if (expiresAt == null) return null;
    final now = DateTime.now();
    if (now.isAfter(expiresAt!)) return Duration.zero;
    return expiresAt!.difference(now);
  }

  bool get isTemporary {
    return expiresAt != null;
  }
}

// Permission constants for easy reference
class ChatPermissions {
  static const String sendMessages = 'send_messages';
  static const String sendFiles = 'send_files';
  static const String sendLinks = 'send_links';
  static const String mentionUsers = 'mention_users';
  static const String mentionEveryone = 'mention_everyone';
  static const String editMessages = 'edit_messages';
  static const String deleteMessages = 'delete_messages';
  static const String pinMessages = 'pin_messages';
  static const String inviteUsers = 'invite_users';
  static const String manageUsers = 'manage_users';
  static const String manageRoles = 'manage_roles';
  static const String manageSettings = 'manage_settings';
  static const String deleteOthersMessages = 'delete_others_messages';
  static const String banUsers = 'ban_users';
  static const String muteUsers = 'mute_users';
  static const String viewAuditLog = 'view_audit_log';
  static const String createPolls = 'create_polls';
  static const String createAnnouncements = 'create_announcements';
  static const String reactToMessages = 'react_to_messages';

  static const List<String> allPermissions = [
    sendMessages,
    sendFiles,
    sendLinks,
    mentionUsers,
    mentionEveryone,
    editMessages,
    deleteMessages,
    pinMessages,
    inviteUsers,
    manageUsers,
    manageRoles,
    manageSettings,
    deleteOthersMessages,
    banUsers,
    muteUsers,
    viewAuditLog,
    createPolls,
    createAnnouncements,
    reactToMessages,
  ];

  static const List<String> basicUserPermissions = [
    sendMessages,
    sendFiles,
    sendLinks,
    mentionUsers,
    editMessages,
    deleteMessages,
    reactToMessages,
  ];

  static const List<String> moderatorPermissions = [
    ...basicUserPermissions,
    mentionEveryone,
    pinMessages,
    inviteUsers,
    deleteOthersMessages,
    muteUsers,
    createPolls,
  ];

  static const List<String> adminPermissions = [
    ...moderatorPermissions,
    manageUsers,
    manageRoles,
    manageSettings,
    banUsers,
    viewAuditLog,
    createAnnouncements,
  ];
}
