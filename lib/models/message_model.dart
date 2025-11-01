enum MessageDeliveryStatus {
  sending, // Message is being sent
  sent, // Message reached server
  delivered, // Message delivered to recipient device
  read, // Message was read by recipient
  failed, // Message failed to send
}

enum ReadReceiptType {
  individual, // Single user read receipt
  group, // Group chat read receipt
  channel, // Channel read receipt
}

class Message {
  final String id;
  final String? recipientId;
  final String senderId;
  final String senderName;
  final String? senderImage;
  final String content;
  final DateTime timestamp;
  final MessageType type;
  final String? fileUrl;
  final String? fileName;
  final String? fileSize;
  final String? fileType;
  final int? fileBytes;
  final bool isRead;
  final String? replyTo; // ID of the message being replied to
  final Message? parentMessage; // The actual parent message object
  final List<Message> replies; // List of reply messages
  final int replyCount; // Number of replies
  final List<String> readBy;
  final DateTime? readAt;
  final bool isDelivered;
  final List<Reaction> reactions;
  final List<String> mentions;
  final bool isEdited;
  final DateTime? editedAt;
  final String? chatId;
  final FileStatus fileStatus;
  final double? uploadProgress;
  final String? localFilePath;

  // 🔒 NEW SECURE CHAT FEATURES
  final bool isEncrypted;
  final String? encryptedContent;
  final String? encryptionKey;
  final String? encryptionIv;
  final String? encryptionAlgorithm;
  final DateTime? expiresAt;
  final bool isExpired;
  final bool isSelfDestructing;
  final Duration? selfDestructDuration;
  final bool isRecalled;
  final String? recalledBy;
  final DateTime? recalledAt;
  final String? originalContent; // For recalled messages
  final bool screenshotDetected;
  final DateTime? screenshotDetectedAt;
  final String? screenshotDetectedBy;
  final Map<String, dynamic> securityMetadata;

  // 🔄 NEW MESSAGE STATUS TRACKING FIELDS
  final MessageDeliveryStatus deliveryStatus;
  final List<String> deliveredTo;
  final DateTime? deliveredAt;
  final Map<String, DateTime> readReceipts;
  final DateTime? sentAt;
  final String? failureReason;

  Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderImage,
    required this.content,
    required this.timestamp,
    this.type = MessageType.text,
    this.recipientId,
    this.fileUrl,
    this.fileName,
    this.fileSize,
    this.fileType,
    this.fileBytes,
    this.isRead = false,
    this.replyTo,
    this.parentMessage,
    this.replies = const [],
    this.replyCount = 0,
    this.readBy = const [],
    this.readAt,
    this.isDelivered = false,
    this.reactions = const [],
    this.mentions = const [],
    this.isEdited = false,
    this.editedAt,
    this.chatId,
    this.fileStatus = FileStatus.none,
    this.uploadProgress,
    this.localFilePath,

    // 🔒 NEW SECURITY FIELDS
    this.isEncrypted = false,
    this.encryptedContent,
    this.encryptionKey,
    this.encryptionIv,
    this.encryptionAlgorithm,
    this.expiresAt,
    this.isExpired = false,
    this.isSelfDestructing = false,
    this.selfDestructDuration,
    this.isRecalled = false,
    this.recalledBy,
    this.recalledAt,
    this.originalContent,
    this.screenshotDetected = false,
    this.screenshotDetectedAt,
    this.screenshotDetectedBy,
    this.securityMetadata = const {},

    // 🔄 NEW MESSAGE STATUS FIELDS
    this.deliveryStatus = MessageDeliveryStatus.sending,
    this.deliveredTo = const [],
    this.deliveredAt,
    this.readReceipts = const {},
    this.sentAt,
    this.failureReason,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'senderImage': senderImage,
      'content': content,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'type': type.toString(),
      'recipientId': recipientId,
      'fileUrl': fileUrl,
      'fileName': fileName,
      'fileSize': fileSize,
      'fileType': fileType,
      'fileBytes': fileBytes,
      'isRead': isRead,
      'replyTo': replyTo,
      'replyCount': replyCount,
      'readBy': readBy,
      'readAt': readAt?.millisecondsSinceEpoch,
      'isDelivered': isDelivered,
      'reactions': reactions.map((r) => r.toMap()).toList(),
      'mentions': mentions,
      'isEdited': isEdited,
      'editedAt': editedAt?.millisecondsSinceEpoch,
      'chatId': chatId,
      'fileStatus': fileStatus.toString(),
      'uploadProgress': uploadProgress,
      'localFilePath': localFilePath,

      // 🔒 NEW SECURITY FIELDS
      'isEncrypted': isEncrypted,
      'encryptedContent': encryptedContent,
      'encryptionKey': encryptionKey,
      'encryptionIv': encryptionIv,
      'encryptionAlgorithm': encryptionAlgorithm,
      'expiresAt': expiresAt?.millisecondsSinceEpoch,
      'isExpired': isExpired,
      'isSelfDestructing': isSelfDestructing,
      'selfDestructDuration': selfDestructDuration?.inMilliseconds,
      'isRecalled': isRecalled,
      'recalledBy': recalledBy,
      'recalledAt': recalledAt?.millisecondsSinceEpoch,
      'originalContent': originalContent,
      'screenshotDetected': screenshotDetected,
      'screenshotDetectedAt': screenshotDetectedAt?.millisecondsSinceEpoch,
      'screenshotDetectedBy': screenshotDetectedBy,
      'securityMetadata': securityMetadata,

      // 🔄 NEW STATUS FIELDS
      'deliveryStatus': deliveryStatus.toString(),
      'deliveredTo': deliveredTo,
      'deliveredAt': deliveredAt?.millisecondsSinceEpoch,
      'readReceipts': readReceipts.map(
        (key, value) => MapEntry(key, value.millisecondsSinceEpoch),
      ),
      'sentAt': sentAt?.millisecondsSinceEpoch,
      'failureReason': failureReason,
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    // Parse read receipts
    final readReceiptsMap = <String, DateTime>{};
    if (map['readReceipts'] != null) {
      final receipts = Map<String, dynamic>.from(map['readReceipts']);
      receipts.forEach((userId, timestamp) {
        readReceiptsMap[userId] = DateTime.fromMillisecondsSinceEpoch(
          timestamp as int,
        );
      });
    }

    return Message(
      id: map['id'],
      senderId: map['senderId'],
      recipientId: map['recipientId'] as String?,
      senderName: map['senderName'],
      senderImage: map['senderImage'],
      content: map['content'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      type: MessageType.values.firstWhere(
        (e) => e.toString() == map['type'],
        orElse: () => MessageType.text,
      ),
      fileUrl: map['fileUrl'],
      fileName: map['fileName'],
      fileSize: map['fileSize'],
      fileType: map['fileType'],
      fileBytes: map['fileBytes'],
      isRead: map['isRead'] ?? false,
      replyTo: map['replyTo'],
      replyCount: map['replyCount'] ?? 0,
      readBy: List<String>.from(map['readBy'] ?? []),
      readAt: map['readAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['readAt'])
          : null,
      isDelivered: map['isDelivered'] ?? false,
      reactions: List<dynamic>.from(
        map['reactions'] ?? [],
      ).map((r) => Reaction.fromMap(r)).toList(),
      mentions: List<String>.from(map['mentions'] ?? []),
      isEdited: map['isEdited'] ?? false,
      editedAt: map['editedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['editedAt'])
          : null,
      chatId: map['chatId'],
      fileStatus: FileStatus.values.firstWhere(
        (e) => e.toString() == map['fileStatus'],
        orElse: () => FileStatus.none,
      ),
      uploadProgress: map['uploadProgress']?.toDouble(),
      localFilePath: map['localFilePath'],

      // 🔒 NEW SECURITY FIELDS
      isEncrypted: map['isEncrypted'] ?? false,
      encryptedContent: map['encryptedContent'],
      encryptionKey: map['encryptionKey'],
      encryptionIv: map['encryptionIv'],
      encryptionAlgorithm: map['encryptionAlgorithm'],
      expiresAt: map['expiresAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['expiresAt'])
          : null,
      isExpired: map['isExpired'] ?? false,
      isSelfDestructing: map['isSelfDestructing'] ?? false,
      selfDestructDuration: map['selfDestructDuration'] != null
          ? Duration(milliseconds: map['selfDestructDuration'])
          : null,
      isRecalled: map['isRecalled'] ?? false,
      recalledBy: map['recalledBy'],
      recalledAt: map['recalledAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['recalledAt'])
          : null,
      originalContent: map['originalContent'],
      screenshotDetected: map['screenshotDetected'] ?? false,
      screenshotDetectedAt: map['screenshotDetectedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['screenshotDetectedAt'])
          : null,
      screenshotDetectedBy: map['screenshotDetectedBy'],
      securityMetadata: Map<String, dynamic>.from(
        map['securityMetadata'] ?? {},
      ),

      // 🔄 NEW STATUS FIELDS
      deliveryStatus: _parseDeliveryStatus(map['deliveryStatus']),
      deliveredTo: List<String>.from(map['deliveredTo'] ?? []),
      deliveredAt: map['deliveredAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['deliveredAt'])
          : null,
      readReceipts: readReceiptsMap,
      sentAt: map['sentAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['sentAt'])
          : null,
      failureReason: map['failureReason'],
    );
  }

  static MessageDeliveryStatus _parseDeliveryStatus(String? statusString) {
    if (statusString == null) return MessageDeliveryStatus.sending;

    switch (statusString) {
      case 'MessageDeliveryStatus.sending':
        return MessageDeliveryStatus.sending;
      case 'MessageDeliveryStatus.sent':
        return MessageDeliveryStatus.sent;
      case 'MessageDeliveryStatus.delivered':
        return MessageDeliveryStatus.delivered;
      case 'MessageDeliveryStatus.read':
        return MessageDeliveryStatus.read;
      case 'MessageDeliveryStatus.failed':
        return MessageDeliveryStatus.failed;
      default:
        return MessageDeliveryStatus.sending;
    }
  }

  Message copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? senderImage,
    String? content,
    DateTime? timestamp,
    MessageType? type,
    String? fileUrl,
    String? fileName,
    String? fileSize,
    String? fileType,
    int? fileBytes,
    bool? isRead,
    String? replyTo,
    Message? parentMessage,
    List<Message>? replies,
    int? replyCount,
    List<String>? readBy,
    DateTime? readAt,
    bool? isDelivered,
    List<Reaction>? reactions,
    List<String>? mentions,
    bool? isEdited,
    DateTime? editedAt,
    String? chatId,
    FileStatus? fileStatus,
    double? uploadProgress,
    String? localFilePath,

    // 🔒 NEW SECURITY FIELDS
    bool? isEncrypted,
    String? encryptedContent,
    String? encryptionKey,
    String? encryptionIv,
    String? encryptionAlgorithm,
    DateTime? expiresAt,
    bool? isExpired,
    bool? isSelfDestructing,
    Duration? selfDestructDuration,
    bool? isRecalled,
    String? recalledBy,
    DateTime? recalledAt,
    String? originalContent,
    bool? screenshotDetected,
    DateTime? screenshotDetectedAt,
    String? screenshotDetectedBy,
    Map<String, dynamic>? securityMetadata,

    // 🔄 NEW STATUS FIELDS
    MessageDeliveryStatus? deliveryStatus,
    List<String>? deliveredTo,
    DateTime? deliveredAt,
    Map<String, DateTime>? readReceipts,
    DateTime? sentAt,
    String? failureReason,
  }) {
    return Message(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderImage: senderImage ?? this.senderImage,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      fileType: fileType ?? this.fileType,
      fileBytes: fileBytes ?? this.fileBytes,
      isRead: isRead ?? this.isRead,
      replyTo: replyTo ?? this.replyTo,
      parentMessage: parentMessage ?? this.parentMessage,
      replies: replies ?? this.replies,
      replyCount: replyCount ?? this.replyCount,
      readBy: readBy ?? this.readBy,
      readAt: readAt ?? this.readAt,
      isDelivered: isDelivered ?? this.isDelivered,
      reactions: reactions ?? this.reactions,
      mentions: mentions ?? this.mentions,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      chatId: chatId ?? this.chatId,
      fileStatus: fileStatus ?? this.fileStatus,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      localFilePath: localFilePath ?? this.localFilePath,

      // 🔒 NEW SECURITY FIELDS
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptedContent: encryptedContent ?? this.encryptedContent,
      encryptionKey: encryptionKey ?? this.encryptionKey,
      encryptionIv: encryptionIv ?? this.encryptionIv,
      encryptionAlgorithm: encryptionAlgorithm ?? this.encryptionAlgorithm,
      expiresAt: expiresAt ?? this.expiresAt,
      isExpired: isExpired ?? this.isExpired,
      isSelfDestructing: isSelfDestructing ?? this.isSelfDestructing,
      selfDestructDuration: selfDestructDuration ?? this.selfDestructDuration,
      isRecalled: isRecalled ?? this.isRecalled,
      recalledBy: recalledBy ?? this.recalledBy,
      recalledAt: recalledAt ?? this.recalledAt,
      originalContent: originalContent ?? this.originalContent,
      screenshotDetected: screenshotDetected ?? this.screenshotDetected,
      screenshotDetectedAt: screenshotDetectedAt ?? this.screenshotDetectedAt,
      screenshotDetectedBy: screenshotDetectedBy ?? this.screenshotDetectedBy,
      securityMetadata: securityMetadata ?? this.securityMetadata,

      // 🔄 NEW STATUS FIELDS
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      deliveredTo: deliveredTo ?? this.deliveredTo,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readReceipts: readReceipts ?? this.readReceipts,
      sentAt: sentAt ?? this.sentAt,
      failureReason: failureReason ?? this.failureReason,
    );
  }

  // ========== ENHANCED MESSAGE STATUS METHODS ==========

  /// Update delivery status
  Message updateDeliveryStatus(
    MessageDeliveryStatus newStatus, {
    DateTime? timestamp,
    String? failureReason,
  }) {
    return copyWith(
      deliveryStatus: newStatus,
      sentAt: newStatus == MessageDeliveryStatus.sent
          ? timestamp ?? DateTime.now()
          : sentAt,
      deliveredAt: newStatus == MessageDeliveryStatus.delivered
          ? timestamp ?? DateTime.now()
          : deliveredAt,
      failureReason: failureReason,
      isDelivered: newStatus.index >= MessageDeliveryStatus.delivered.index,
    );
  }

  /// Mark message as delivered to specific user
  Message markAsDeliveredTo(String userId, {DateTime? timestamp}) {
    final updatedDeliveredTo = List<String>.from(deliveredTo);
    if (!updatedDeliveredTo.contains(userId)) {
      updatedDeliveredTo.add(userId);
    }

    return copyWith(
      deliveredTo: updatedDeliveredTo,
      deliveredAt: timestamp ?? DateTime.now(),
      deliveryStatus: MessageDeliveryStatus.delivered,
      isDelivered: true,
    );
  }

  /// Mark message as read by specific user
  Message markAsReadBy(String userId, {DateTime? timestamp}) {
    final updatedReadBy = List<String>.from(readBy);
    if (!updatedReadBy.contains(userId)) {
      updatedReadBy.add(userId);
    }

    final updatedReadReceipts = Map<String, DateTime>.from(readReceipts);
    updatedReadReceipts[userId] = timestamp ?? DateTime.now();

    return copyWith(
      readBy: updatedReadBy,
      readAt: timestamp ?? DateTime.now(),
      readReceipts: updatedReadReceipts,
      deliveryStatus: MessageDeliveryStatus.read,
      isRead: true,
    );
  }

  /// Get read receipt for specific user
  DateTime? getReadReceipt(String userId) {
    return readReceipts[userId];
  }

  /// Check if message is read by specific user
  bool isReadByUser(String userId) {
    return readReceipts.containsKey(userId);
  }

  /// Get delivery status icon
  String get deliveryStatusIcon {
    switch (deliveryStatus) {
      case MessageDeliveryStatus.sending:
        return '🕒';
      case MessageDeliveryStatus.sent:
        return '✓';
      case MessageDeliveryStatus.delivered:
        return '✓✓';
      case MessageDeliveryStatus.read:
        return '👁️';
      case MessageDeliveryStatus.failed:
        return '❌';
    }
  }

  /// Get delivery status text
  String get deliveryStatusText {
    switch (deliveryStatus) {
      case MessageDeliveryStatus.sending:
        return 'Sending...';
      case MessageDeliveryStatus.sent:
        return 'Sent';
      case MessageDeliveryStatus.delivered:
        return 'Delivered';
      case MessageDeliveryStatus.read:
        return 'Read';
      case MessageDeliveryStatus.failed:
        return 'Failed: ${failureReason ?? "Unknown error"}';
    }
  }

  /// Get delivery status color
  int get deliveryStatusColor {
    switch (deliveryStatus) {
      case MessageDeliveryStatus.sending:
        return 0xFF666666; // Gray
      case MessageDeliveryStatus.sent:
        return 0xFF666666; // Gray
      case MessageDeliveryStatus.delivered:
        return 0xFF4CAF50; // Green
      case MessageDeliveryStatus.read:
        return 0xFF2196F3; // Blue
      case MessageDeliveryStatus.failed:
        return 0xFFF44336; // Red
    }
  }

  /// Check if message was successfully delivered
  bool get isSuccessfullyDelivered {
    return deliveryStatus.index >= MessageDeliveryStatus.delivered.index;
  }

  /// Get time since message was read by a user
  Duration? getTimeSinceRead(String userId) {
    final readTime = readReceipts[userId];
    if (readTime == null) return null;
    return DateTime.now().difference(readTime);
  }

  /// Get formatted read time for display
  String? getFormattedReadTime(String userId) {
    final readTime = readReceipts[userId];
    if (readTime == null) return null;

    final now = DateTime.now();
    final difference = now.difference(readTime);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }

  // ========== THREAD-RELATED METHODS ==========

  /// Check if this message is a reply
  bool get isReply => replyTo != null && replyTo!.isNotEmpty;

  /// Check if this message has replies
  bool get hasReplies => replyCount > 0 || replies.isNotEmpty;

  /// Get the number of replies (cached count or actual replies length)
  int get totalReplies => replyCount > 0 ? replyCount : replies.length;

  /// Add a reply to this message
  Message addReply(Message reply) {
    final updatedReplies = List<Message>.from(replies)..add(reply);
    return copyWith(replies: updatedReplies, replyCount: updatedReplies.length);
  }

  /// Remove a reply from this message
  Message removeReply(String replyId) {
    final updatedReplies = replies
        .where((reply) => reply.id != replyId)
        .toList();
    return copyWith(replies: updatedReplies, replyCount: updatedReplies.length);
  }

  // ========== FILE-RELATED METHODS ==========

  bool get hasFile => fileUrl != null && fileUrl!.isNotEmpty;

  bool get isImageFile {
    final type = fileType?.toLowerCase() ?? _inferFileTypeFromName();
    return type == 'image' ||
        (fileName?.toLowerCase().endsWith('.jpg') ?? false) ||
        (fileName?.toLowerCase().endsWith('.jpeg') ?? false) ||
        (fileName?.toLowerCase().endsWith('.png') ?? false) ||
        (fileName?.toLowerCase().endsWith('.gif') ?? false);
  }

  bool get isDocumentFile {
    final type = fileType?.toLowerCase() ?? _inferFileTypeFromName();
    return type == 'pdf' ||
        type == 'word' ||
        type == 'excel' ||
        type == 'powerpoint' ||
        (fileName?.toLowerCase().endsWith('.pdf') ?? false) ||
        (fileName?.toLowerCase().endsWith('.doc') ?? false) ||
        (fileName?.toLowerCase().endsWith('.docx') ?? false) ||
        (fileName?.toLowerCase().endsWith('.xls') ?? false) ||
        (fileName?.toLowerCase().endsWith('.xlsx') ?? false);
  }

  bool get isVideoFile {
    final type = fileType?.toLowerCase() ?? _inferFileTypeFromName();
    return type == 'video' ||
        (fileName?.toLowerCase().endsWith('.mp4') ?? false) ||
        (fileName?.toLowerCase().endsWith('.mov') ?? false) ||
        (fileName?.toLowerCase().endsWith('.avi') ?? false);
  }

  bool get isAudioFile {
    final type = fileType?.toLowerCase() ?? _inferFileTypeFromName();
    return type == 'audio' ||
        (fileName?.toLowerCase().endsWith('.mp3') ?? false) ||
        (fileName?.toLowerCase().endsWith('.wav') ?? false) ||
        (fileName?.toLowerCase().endsWith('.aac') ?? false);
  }

  String? get fileExtension {
    if (fileName == null) return null;
    final parts = fileName!.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : null;
  }

  String get displayFileType {
    if (!hasFile) return 'Unknown';

    final type = fileType?.toLowerCase() ?? _inferFileTypeFromName();

    switch (type) {
      case 'image':
        return 'Image';
      case 'video':
        return 'Video';
      case 'audio':
        return 'Audio';
      case 'pdf':
        return 'PDF Document';
      case 'word':
        return 'Word Document';
      case 'excel':
        return 'Excel Spreadsheet';
      case 'powerpoint':
        return 'PowerPoint';
      case 'archive':
        return 'Archive';
      case 'text':
        return 'Text File';
      default:
        return 'File';
    }
  }

  String get fileIcon {
    if (!hasFile) return '📎';

    final type = fileType?.toLowerCase() ?? _inferFileTypeFromName();

    switch (type) {
      case 'image':
        return '🖼️';
      case 'video':
        return '🎥';
      case 'audio':
        return '🎵';
      case 'pdf':
        return '📄';
      case 'word':
        return '📝';
      case 'excel':
        return '📊';
      case 'powerpoint':
        return '📑';
      case 'archive':
        return '📦';
      case 'text':
        return '📃';
      default:
        return '📎';
    }
  }

  String get displayFileSize {
    if (fileSize != null) return fileSize!;
    if (fileBytes == null) return 'Unknown size';

    final bytes = fileBytes!;
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1048576) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / 1048576).toStringAsFixed(1)} MB';
    }
  }

  String _inferFileTypeFromName() {
    if (fileName == null) return 'file';

    final name = fileName!.toLowerCase();

    if (name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png') ||
        name.endsWith('.gif') ||
        name.endsWith('.bmp') ||
        name.endsWith('.webp')) {
      return 'image';
    } else if (name.endsWith('.mp4') ||
        name.endsWith('.mov') ||
        name.endsWith('.avi') ||
        name.endsWith('.wmv')) {
      return 'video';
    } else if (name.endsWith('.mp3') ||
        name.endsWith('.wav') ||
        name.endsWith('.aac') ||
        name.endsWith('.ogg')) {
      return 'audio';
    } else if (name.endsWith('.pdf')) {
      return 'pdf';
    } else if (name.endsWith('.doc') || name.endsWith('.docx')) {
      return 'word';
    } else if (name.endsWith('.xls') || name.endsWith('.xlsx')) {
      return 'excel';
    } else if (name.endsWith('.ppt') || name.endsWith('.pptx')) {
      return 'powerpoint';
    } else if (name.endsWith('.zip') || name.endsWith('.rar')) {
      return 'archive';
    } else if (name.endsWith('.txt')) {
      return 'text';
    } else {
      return 'file';
    }
  }

  // ========== REACTION METHODS ==========

  bool hasReactionFromUser(String userId) {
    return reactions.any((reaction) => reaction.userId == userId);
  }

  Reaction? getUserReaction(String userId) {
    try {
      return reactions.firstWhere((reaction) => reaction.userId == userId);
    } catch (e) {
      return null;
    }
  }

  int getReactionCount(String emoji) {
    return reactions.where((reaction) => reaction.emoji == emoji).length;
  }

  List<String> getUniqueReactionEmojis() {
    return reactions.map((reaction) => reaction.emoji).toSet().toList();
  }

  bool hasUserReactedWith(String userId, String emoji) {
    return reactions.any(
      (reaction) => reaction.userId == userId && reaction.emoji == emoji,
    );
  }

  List<Reaction> getReactionsForEmoji(String emoji) {
    return reactions.where((reaction) => reaction.emoji == emoji).toList();
  }

  // 🔒 ========== NEW SECURITY & ENCRYPTION METHODS ==========

  /// Check if message is encrypted
  bool get isSecureMessage => isEncrypted;

  /// Check if message has expired
  bool get hasExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Check if message is currently self-destructing
  bool get isSelfDestructingNow {
    if (!isSelfDestructing || selfDestructDuration == null) return false;
    final expirationTime = timestamp.add(selfDestructDuration!);
    return DateTime.now().isAfter(expirationTime);
  }

  /// Get remaining time before self-destruction
  Duration? get remainingSelfDestructTime {
    if (!isSelfDestructing || selfDestructDuration == null) return null;
    final expirationTime = timestamp.add(selfDestructDuration!);
    final now = DateTime.now();
    if (now.isAfter(expirationTime)) return Duration.zero;
    return expirationTime.difference(now);
  }

  /// Check if message can be recalled
  bool canBeRecalled(String userId, {Duration? recallWindow}) {
    if (isRecalled) return false;
    if (senderId != userId) return false;

    final window = recallWindow ?? const Duration(minutes: 10);
    final timeSinceSent = DateTime.now().difference(timestamp);
    return timeSinceSent <= window;
  }

  /// Check if screenshot was detected for this message
  bool get hasScreenshotDetected => screenshotDetected;

  /// Get the actual content to display (handles recalled/expired messages)
  String get displayContent {
    if (isRecalled) {
      return originalContent != null
          ? '[This message was recalled: $originalContent]'
          : '[This message was recalled]';
    }

    if (hasExpired || isExpired) {
      return '[This message has expired]';
    }

    if (isSelfDestructingNow) {
      return '[This message has self-destructed]';
    }

    return content;
  }

  /// Get security status indicator
  String get securityStatus {
    if (isRecalled) return 'Recalled';
    if (hasExpired) return 'Expired';
    if (isSelfDestructingNow) return 'Destroyed';
    if (screenshotDetected) return 'Screenshot Detected';
    if (isEncrypted) return 'Encrypted';
    return 'Standard';
  }

  /// Get security icon based on status
  String get securityIcon {
    if (isRecalled) return '↩️';
    if (hasExpired) return '⏰';
    if (isSelfDestructingNow) return '💥';
    if (screenshotDetected) return '📸';
    if (isEncrypted) return '🔒';
    return '🔓';
  }

  /// Check if message content should be hidden (for security)
  bool get shouldHideContent {
    return isRecalled || hasExpired || isSelfDestructingNow;
  }

  /// Create a recalled version of this message
  Message recallMessage(String recalledByUserId) {
    return copyWith(
      isRecalled: true,
      recalledBy: recalledByUserId,
      recalledAt: DateTime.now(),
      originalContent: content,
      content: '[This message was recalled]',
    );
  }

  /// Create an expired version of this message
  Message markAsExpired() {
    return copyWith(isExpired: true, content: '[This message has expired]');
  }

  /// Mark screenshot as detected
  Message markScreenshotDetected(String detectedBy) {
    return copyWith(
      screenshotDetected: true,
      screenshotDetectedAt: DateTime.now(),
      screenshotDetectedBy: detectedBy,
    );
  }

  /// Encrypt the message content
  Message encryptMessage({
    required String encryptedContent,
    required String key,
    required String iv,
    required String algorithm,
  }) {
    return copyWith(
      isEncrypted: true,
      encryptedContent: encryptedContent,
      encryptionKey: key,
      encryptionIv: iv,
      encryptionAlgorithm: algorithm,
      content: '[Encrypted Message]', // Display placeholder
    );
  }

  /// Decrypt the message content (in real implementation, this would use the key)
  Message decryptMessage(String decryptedContent) {
    return copyWith(content: decryptedContent, isEncrypted: false);
  }

  /// Set self-destruct timer
  Message setSelfDestruct(Duration duration) {
    return copyWith(
      isSelfDestructing: true,
      selfDestructDuration: duration,
      expiresAt: timestamp.add(duration),
    );
  }

  /// Check if message mentions specific users
  bool mentionsUser(String userId) {
    return mentions.contains(userId);
  }

  /// Extract all user mentions from content
  List<String> extractUserMentions() {
    final mentionRegex = RegExp(r'@(\w+)');
    final matches = mentionRegex.allMatches(content);
    return matches.map((match) => match.group(1)!).toList();
  }

  /// Validate message against security policies
  List<String> validateSecurity({required int maxMessageLength}) {
    final errors = <String>[];

    if (content.length > maxMessageLength) {
      errors.add(
        'Message exceeds maximum length of $maxMessageLength characters',
      );
    }

    if (isEncrypted && encryptedContent == null) {
      errors.add('Encrypted message must have encrypted content');
    }

    if (isSelfDestructing && selfDestructDuration == null) {
      errors.add('Self-destructing message must have a duration');
    }

    return errors;
  }

  /// Get security metadata value
  dynamic getSecurityMetadata(String key) {
    return securityMetadata[key];
  }

  /// Set security metadata value
  Message setSecurityMetadata(String key, dynamic value) {
    final updatedMetadata = Map<String, dynamic>.from(securityMetadata);
    updatedMetadata[key] = value;
    return copyWith(securityMetadata: updatedMetadata);
  }

  /// Check if message is visible to user (not recalled/expired)
  bool isVisibleToUser(String userId) {
    if (isRecalled && recalledBy != userId) return false;
    if (hasExpired) return false;
    if (isSelfDestructingNow) return false;
    return true;
  }

  /// Get time until expiration
  Duration? get timeUntilExpiration {
    if (expiresAt == null) return null;
    final now = DateTime.now();
    if (now.isAfter(expiresAt!)) return Duration.zero;
    return expiresAt!.difference(now);
  }

  /// Format remaining time for display
  String get remainingTimeDisplay {
    if (expiresAt == null) return '';

    final remaining = timeUntilExpiration;
    if (remaining == null || remaining <= Duration.zero) return 'Expired';

    if (remaining.inDays > 0)
      return '${remaining.inDays}d ${remaining.inHours.remainder(24)}h';
    if (remaining.inHours > 0)
      return '${remaining.inHours}h ${remaining.inMinutes.remainder(60)}m';
    if (remaining.inMinutes > 0)
      return '${remaining.inMinutes}m ${remaining.inSeconds.remainder(60)}s';
    return '${remaining.inSeconds}s';
  }
}

class Reaction {
  final String emoji;
  final String userId;
  final String userName;
  final DateTime timestamp;

  Reaction({
    required this.emoji,
    required this.userId,
    required this.timestamp,
    this.userName = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'emoji': emoji,
      'userId': userId,
      'userName': userName,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory Reaction.fromMap(Map<String, dynamic> map) {
    return Reaction(
      emoji: map['emoji'],
      userId: map['userId'],
      userName: map['userName'] ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
    );
  }

  Reaction copyWith({
    String? emoji,
    String? userId,
    String? userName,
    DateTime? timestamp,
  }) {
    return Reaction(
      emoji: emoji ?? this.emoji,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

enum MessageType { text, image, file, video, audio, system, poll, announcement }

enum FileStatus {
  none,
  uploading,
  uploaded,
  downloadQueued,
  downloading,
  downloaded,
  failed,
  cancelled,
}
