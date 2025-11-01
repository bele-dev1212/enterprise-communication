import 'package:flutter/material.dart';

class Announcement {
  final String id;
  final String title;
  final String content;
  final String authorId;
  final String authorName;
  final String? authorImageUrl; // ADDED
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isPinned;
  final List<String> targetDepartments;
  final List<String> targetTeams;
  final List<String> readBy;
  final List<Comment> comments;
  final List<String> attachments;
  final bool isImportant;
  final DateTime? expiryDate;
  final AnnouncementType type; // ADDED
  final int priority; // ADDED

  Announcement({
    required this.id,
    required this.title,
    required this.content,
    required this.authorId,
    required this.authorName,
    this.authorImageUrl, // ADDED
    required this.createdAt,
    this.updatedAt,
    this.isPinned = false,
    this.targetDepartments = const [],
    this.targetTeams = const [],
    this.readBy = const [],
    this.comments = const [],
    this.attachments = const [],
    this.isImportant = false,
    this.expiryDate,
    this.type = AnnouncementType.general, // ADDED
    this.priority = 1, // ADDED
  });

  // ADDED: Check if announcement is expired
  bool get isExpired =>
      expiryDate != null && DateTime.now().isAfter(expiryDate!);

  // ADDED: Check if user can view this announcement
  bool canUserView(
    String userId,
    List<String> userDepartments,
    List<String> userTeams,
  ) {
    // Check if user is the author
    if (authorId == userId) return true;

    // Check if announcement is targeted to specific departments
    if (targetDepartments.isNotEmpty) {
      final hasMatchingDepartment = targetDepartments.any(
        (dept) => userDepartments.contains(dept),
      );
      if (!hasMatchingDepartment) return false;
    }

    // Check if announcement is targeted to specific teams
    if (targetTeams.isNotEmpty) {
      final hasMatchingTeam = targetTeams.any(
        (team) => userTeams.contains(team),
      );
      if (!hasMatchingTeam) return false;
    }

    return true;
  }

  // ADDED: Check if user has read this announcement
  bool hasUserRead(String userId) {
    return readBy.contains(userId);
  }

  // ADDED: Get unread comments count for user
  int getUnreadCommentsCount(String userId) {
    // This would need additional logic to track read comments
    // For now, return total comments if user hasn't read any
    return hasUserRead(userId) ? 0 : comments.length;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'authorId': authorId,
      'authorName': authorName,
      'authorImageUrl': authorImageUrl, // ADDED
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'isPinned': isPinned,
      'targetDepartments': targetDepartments,
      'targetTeams': targetTeams,
      'readBy': readBy,
      'comments': comments.map((c) => c.toMap()).toList(),
      'attachments': attachments,
      'isImportant': isImportant,
      'expiryDate': expiryDate?.millisecondsSinceEpoch,
      'type': type.index, // ADDED
      'priority': priority, // ADDED
    };
  }

  factory Announcement.fromMap(Map<String, dynamic> map) {
    return Announcement(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      authorImageUrl: map['authorImageUrl'], // ADDED
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : null,
      isPinned: map['isPinned'] ?? false,
      targetDepartments: List<String>.from(map['targetDepartments'] ?? []),
      targetTeams: List<String>.from(map['targetTeams'] ?? []),
      readBy: List<String>.from(map['readBy'] ?? []),
      comments: List<dynamic>.from(
        map['comments'] ?? [],
      ).map((c) => Comment.fromMap(c)).toList(),
      attachments: List<String>.from(map['attachments'] ?? []),
      isImportant: map['isImportant'] ?? false,
      expiryDate: map['expiryDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['expiryDate'])
          : null,
      type: AnnouncementType.values[map['type'] ?? 0], // ADDED
      priority: map['priority'] ?? 1, // ADDED
    );
  }

  // ADDED: CopyWith method for updates
  Announcement copyWith({
    String? id,
    String? title,
    String? content,
    String? authorId,
    String? authorName,
    String? authorImageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPinned,
    List<String>? targetDepartments,
    List<String>? targetTeams,
    List<String>? readBy,
    List<Comment>? comments,
    List<String>? attachments,
    bool? isImportant,
    DateTime? expiryDate,
    AnnouncementType? type,
    int? priority,
  }) {
    return Announcement(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorImageUrl: authorImageUrl ?? this.authorImageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
      targetDepartments: targetDepartments ?? this.targetDepartments,
      targetTeams: targetTeams ?? this.targetTeams,
      readBy: readBy ?? this.readBy,
      comments: comments ?? this.comments,
      attachments: attachments ?? this.attachments,
      isImportant: isImportant ?? this.isImportant,
      expiryDate: expiryDate ?? this.expiryDate,
      type: type ?? this.type,
      priority: priority ?? this.priority,
    );
  }

  // ADDED: Add a comment to this announcement
  Announcement addComment(Comment comment) {
    return copyWith(
      comments: [...comments, comment],
      updatedAt: DateTime.now(),
    );
  }

  // ADDED: Mark as read by user
  Announcement markAsRead(String userId) {
    if (!readBy.contains(userId)) {
      return copyWith(readBy: [...readBy, userId]);
    }
    return this;
  }

  // ADDED: Toggle pin status
  Announcement togglePin() {
    return copyWith(isPinned: !isPinned, updatedAt: DateTime.now());
  }

  // ADDED: Get summary for list view
  String get summary {
    if (content.length <= 100) return content;
    return '${content.substring(0, 100)}...';
  }

  // ADDED: Check if announcement is urgent
  bool get isUrgent => priority >= 3 || isImportant;

  // ADDED: Get color based on priority/type
  Color get displayColor {
    if (isUrgent) return Colors.red;
    if (isImportant) return Colors.orange;
    if (type == AnnouncementType.news) return Colors.blue;
    if (type == AnnouncementType.update) return Colors.green;
    return Colors.grey;
  }
}

// ADDED: Announcement types
enum AnnouncementType { general, news, update, emergency, maintenance, event }

class Comment {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorImageUrl; // ADDED
  final String content;
  final DateTime createdAt;
  final List<String> likes;
  final List<Comment> replies;

  Comment({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorImageUrl, // ADDED
    required this.content,
    required this.createdAt,
    this.likes = const [],
    this.replies = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'authorId': authorId,
      'authorName': authorName,
      'authorImageUrl': authorImageUrl, // ADDED
      'content': content,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'likes': likes,
      'replies': replies.map((r) => r.toMap()).toList(),
    };
  }

  factory Comment.fromMap(Map<String, dynamic> map) {
    return Comment(
      id: map['id'] ?? '',
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      authorImageUrl: map['authorImageUrl'], // ADDED
      content: map['content'] ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      likes: List<String>.from(map['likes'] ?? []),
      replies: List<dynamic>.from(
        map['replies'] ?? [],
      ).map((r) => Comment.fromMap(r)).toList(),
    );
  }

  Comment copyWith({
    String? id,
    String? authorId,
    String? authorName,
    String? authorImageUrl,
    String? content,
    DateTime? createdAt,
    List<String>? likes,
    List<Comment>? replies,
  }) {
    return Comment(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorImageUrl: authorImageUrl ?? this.authorImageUrl,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      likes: likes ?? this.likes,
      replies: replies ?? this.replies,
    );
  }

  // ADDED: Toggle like for a user
  Comment toggleLike(String userId) {
    if (likes.contains(userId)) {
      return copyWith(likes: likes.where((id) => id != userId).toList());
    } else {
      return copyWith(likes: [...likes, userId]);
    }
  }

  // ADDED: Add a reply
  Comment addReply(Comment reply) {
    return copyWith(replies: [...replies, reply]);
  }

  // ADDED: Check if user liked this comment
  bool isLikedBy(String userId) {
    return likes.contains(userId);
  }

  // ADDED: Get like count
  int get likeCount => likes.length;

  // ADDED: Get reply count (including nested replies)
  int get totalReplyCount {
    int count = replies.length;
    for (final reply in replies) {
      count += reply.totalReplyCount;
    }
    return count;
  }
}

// ADDED: Helper class for announcement filters
class AnnouncementFilters {
  final Set<AnnouncementType> types;
  final bool showPinnedOnly;
  final bool showUnreadOnly;
  final bool showUrgentOnly;
  final DateTime? fromDate;
  final DateTime? toDate;

  const AnnouncementFilters({
    this.types = const {},
    this.showPinnedOnly = false,
    this.showUnreadOnly = false,
    this.showUrgentOnly = false,
    this.fromDate,
    this.toDate,
  });

  AnnouncementFilters copyWith({
    Set<AnnouncementType>? types,
    bool? showPinnedOnly,
    bool? showUnreadOnly,
    bool? showUrgentOnly,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    return AnnouncementFilters(
      types: types ?? this.types,
      showPinnedOnly: showPinnedOnly ?? this.showPinnedOnly,
      showUnreadOnly: showUnreadOnly ?? this.showUnreadOnly,
      showUrgentOnly: showUrgentOnly ?? this.showUrgentOnly,
      fromDate: fromDate ?? this.fromDate,
      toDate: toDate ?? this.toDate,
    );
  }

  bool shouldShowAnnouncement(Announcement announcement, String userId) {
    // Filter by type
    if (types.isNotEmpty && !types.contains(announcement.type)) {
      return false;
    }

    // Filter by pinned
    if (showPinnedOnly && !announcement.isPinned) {
      return false;
    }

    // Filter by unread
    if (showUnreadOnly && announcement.hasUserRead(userId)) {
      return false;
    }

    // Filter by urgent
    if (showUrgentOnly && !announcement.isUrgent) {
      return false;
    }

    // Filter by date range
    if (fromDate != null && announcement.createdAt.isBefore(fromDate!)) {
      return false;
    }

    if (toDate != null && announcement.createdAt.isAfter(toDate!)) {
      return false;
    }

    return true;
  }
}
