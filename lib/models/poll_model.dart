class Poll {
  final String id;
  final String question;
  final String description;
  final List<PollOption> options;
  final String authorId;
  final String authorName;
  final String? authorImageUrl;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isMultipleChoice;
  final bool isAnonymous;
  final List<String> targetDepartments;
  final List<String> targetTeams;
  final List<String> votedBy;
  final bool isClosed;
  final bool isPinned;
  final PollType type;
  final int priority;
  final List<PollComment> comments;

  // Make allowMultipleSelections a getter instead of a field
  bool get allowMultipleSelections => isMultipleChoice;

  Poll({
    required this.id,
    required this.question,
    this.description = '',
    required this.options,
    required this.authorId,
    required this.authorName,
    this.authorImageUrl,
    required this.createdAt,
    required this.expiresAt,
    this.isMultipleChoice = false,
    this.isAnonymous = false,
    this.targetDepartments = const [],
    this.targetTeams = const [],
    this.votedBy = const [],
    this.isClosed = false,
    this.isPinned = false,
    this.type = PollType.general,
    this.priority = 1,
    this.comments = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'description': description,
      'options': options.map((o) => o.toMap()).toList(),
      'authorId': authorId,
      'authorName': authorName,
      'authorImageUrl': authorImageUrl,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
      'isMultipleChoice': isMultipleChoice,
      'isAnonymous': isAnonymous,
      'targetDepartments': targetDepartments,
      'targetTeams': targetTeams,
      'votedBy': votedBy,
      'isClosed': isClosed,
      'isPinned': isPinned,
      'type': type.index,
      'priority': priority,
      'comments': comments.map((c) => c.toMap()).toList(),
    };
  }

  factory Poll.fromMap(Map<String, dynamic> map) {
    return Poll(
      id: map['id'] ?? '',
      question: map['question'] ?? '',
      description: map['description'] ?? '',
      options: List<dynamic>.from(
        map['options'] ?? [],
      ).map((o) => PollOption.fromMap(o)).toList(),
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      authorImageUrl: map['authorImageUrl'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(map['expiresAt'] ?? 0),
      isMultipleChoice: map['isMultipleChoice'] ?? false,
      isAnonymous: map['isAnonymous'] ?? false,
      targetDepartments: List<String>.from(map['targetDepartments'] ?? []),
      targetTeams: List<String>.from(map['targetTeams'] ?? []),
      votedBy: List<String>.from(map['votedBy'] ?? []),
      isClosed: map['isClosed'] ?? false,
      isPinned: map['isPinned'] ?? false,
      type: PollType.values[map['type'] ?? 0],
      priority: map['priority'] ?? 1,
      comments: List<dynamic>.from(
        map['comments'] ?? [],
      ).map((c) => PollComment.fromMap(c)).toList(),
    );
  }

  int get totalVotes => options.fold(0, (sum, option) => sum + option.votes);
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  bool hasUserVoted(String userId) {
    return votedBy.contains(userId);
  }

  bool canUserView(
    String userId,
    List<String> userDepartments,
    List<String> userTeams,
  ) {
    if (authorId == userId) return true;

    if (targetDepartments.isNotEmpty) {
      final hasMatchingDepartment = targetDepartments.any(
        (dept) => userDepartments.contains(dept),
      );
      if (!hasMatchingDepartment) return false;
    }

    if (targetTeams.isNotEmpty) {
      final hasMatchingTeam = targetTeams.any(
        (team) => userTeams.contains(team),
      );
      if (!hasMatchingTeam) return false;
    }

    return true;
  }

  List<PollOption> getUserSelectedOptions(String userId) {
    return options.where((option) => option.votedBy.contains(userId)).toList();
  }

  Poll copyWith({
    String? id,
    String? question,
    String? description,
    List<PollOption>? options,
    String? authorId,
    String? authorName,
    String? authorImageUrl,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isMultipleChoice,
    bool? isAnonymous,
    List<String>? targetDepartments,
    List<String>? targetTeams,
    List<String>? votedBy,
    bool? isClosed,
    bool? isPinned,
    PollType? type,
    int? priority,
    List<PollComment>? comments,
  }) {
    return Poll(
      id: id ?? this.id,
      question: question ?? this.question,
      description: description ?? this.description,
      options: options ?? this.options,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorImageUrl: authorImageUrl ?? this.authorImageUrl,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isMultipleChoice: isMultipleChoice ?? this.isMultipleChoice,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      targetDepartments: targetDepartments ?? this.targetDepartments,
      targetTeams: targetTeams ?? this.targetTeams,
      votedBy: votedBy ?? this.votedBy,
      isClosed: isClosed ?? this.isClosed,
      isPinned: isPinned ?? this.isPinned,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      comments: comments ?? this.comments,
    );
  }

  Poll addVote(String userId, List<String> optionIds) {
    if (hasUserVoted(userId)) return this;

    final updatedOptions = options.map((option) {
      if (optionIds.contains(option.id)) {
        return option.copyWith(
          votes: option.votes + 1,
          votedBy: [...option.votedBy, userId],
        );
      }
      return option;
    }).toList();

    return copyWith(options: updatedOptions, votedBy: [...votedBy, userId]);
  }

  Poll removeVote(String userId) {
    if (!hasUserVoted(userId)) return this;

    final updatedOptions = options.map((option) {
      if (option.votedBy.contains(userId)) {
        return option.copyWith(
          votes: option.votes - 1,
          votedBy: option.votedBy.where((id) => id != userId).toList(),
        );
      }
      return option;
    }).toList();

    return copyWith(
      options: updatedOptions,
      votedBy: votedBy.where((id) => id != userId).toList(),
    );
  }

  Poll addComment(PollComment comment) {
    return copyWith(comments: [...comments, comment]);
  }

  Poll togglePin() {
    return copyWith(isPinned: !isPinned);
  }

  Poll closePoll() {
    return copyWith(isClosed: true);
  }

  Poll reopenPoll() {
    return copyWith(isClosed: false);
  }

  bool get isActive => !isExpired && !isClosed;

  Duration get timeRemaining => expiresAt.difference(DateTime.now());

  String get formattedTimeRemaining {
    final remaining = timeRemaining;
    if (remaining.inDays > 0) {
      return '${remaining.inDays} day${remaining.inDays != 1 ? 's' : ''}';
    } else if (remaining.inHours > 0) {
      return '${remaining.inHours} hour${remaining.inHours != 1 ? 's' : ''}';
    } else if (remaining.inMinutes > 0) {
      return '${remaining.inMinutes} minute${remaining.inMinutes != 1 ? 's' : ''}';
    } else {
      return 'Less than a minute';
    }
  }

  PollOption? get mostVotedOption {
    if (options.isEmpty) return null;
    return options.reduce((a, b) => a.votes > b.votes ? a : b);
  }

  bool get isUrgent => priority >= 3 || timeRemaining.inHours < 24;
}

class PollOption {
  final String id;
  final String text;
  final int votes;
  final List<String> votedBy;
  final String? imageUrl;
  final String? description;

  PollOption({
    required this.id,
    required this.text,
    this.votes = 0,
    this.votedBy = const [],
    this.imageUrl,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'votes': votes,
      'votedBy': votedBy,
      'imageUrl': imageUrl,
      'description': description,
    };
  }

  factory PollOption.fromMap(Map<String, dynamic> map) {
    return PollOption(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      votes: map['votes'] ?? 0,
      votedBy: List<String>.from(map['votedBy'] ?? []),
      imageUrl: map['imageUrl'],
      description: map['description'],
    );
  }

  PollOption copyWith({
    String? id,
    String? text,
    int? votes,
    List<String>? votedBy,
    String? imageUrl,
    String? description,
  }) {
    return PollOption(
      id: id ?? this.id,
      text: text ?? this.text,
      votes: votes ?? this.votes,
      votedBy: votedBy ?? this.votedBy,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
    );
  }

  double getPercentage(int totalVotes) {
    if (totalVotes == 0) return 0;
    return (votes / totalVotes) * 100;
  }

  bool hasUserVoted(String userId) {
    return votedBy.contains(userId);
  }

  String getFormattedPercentage(int totalVotes) {
    return '${getPercentage(totalVotes).toStringAsFixed(1)}%';
  }
}

enum PollType { general, feedback, decision, event, survey, trivia }

class PollComment {
  final String id;
  final String authorId;
  final String authorName;
  final String? authorImageUrl;
  final String content;
  final DateTime createdAt;
  final List<String> likes;
  final List<PollComment> replies;

  PollComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorImageUrl,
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
      'authorImageUrl': authorImageUrl,
      'content': content,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'likes': likes,
      'replies': replies.map((r) => r.toMap()).toList(),
    };
  }

  factory PollComment.fromMap(Map<String, dynamic> map) {
    return PollComment(
      id: map['id'] ?? '',
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      authorImageUrl: map['authorImageUrl'],
      content: map['content'] ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      likes: List<String>.from(map['likes'] ?? []),
      replies: List<dynamic>.from(
        map['replies'] ?? [],
      ).map((r) => PollComment.fromMap(r)).toList(),
    );
  }

  PollComment copyWith({
    String? id,
    String? authorId,
    String? authorName,
    String? authorImageUrl,
    String? content,
    DateTime? createdAt,
    List<String>? likes,
    List<PollComment>? replies,
  }) {
    return PollComment(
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

  PollComment toggleLike(String userId) {
    if (likes.contains(userId)) {
      return copyWith(likes: likes.where((id) => id != userId).toList());
    } else {
      return copyWith(likes: [...likes, userId]);
    }
  }

  PollComment addReply(PollComment reply) {
    return copyWith(replies: [...replies, reply]);
  }

  bool isLikedBy(String userId) {
    return likes.contains(userId);
  }

  int get likeCount => likes.length;
}

class PollFilters {
  final Set<PollType> types;
  final bool showActiveOnly;
  final bool showClosedOnly;
  final bool showUnvotedOnly;
  final bool showPinnedOnly;
  final bool showUrgentOnly;

  const PollFilters({
    this.types = const {},
    this.showActiveOnly = false,
    this.showClosedOnly = false,
    this.showUnvotedOnly = false,
    this.showPinnedOnly = false,
    this.showUrgentOnly = false,
  });

  PollFilters copyWith({
    Set<PollType>? types,
    bool? showActiveOnly,
    bool? showClosedOnly,
    bool? showUnvotedOnly,
    bool? showPinnedOnly,
    bool? showUrgentOnly,
  }) {
    return PollFilters(
      types: types ?? this.types,
      showActiveOnly: showActiveOnly ?? this.showActiveOnly,
      showClosedOnly: showClosedOnly ?? this.showClosedOnly,
      showUnvotedOnly: showUnvotedOnly ?? this.showUnvotedOnly,
      showPinnedOnly: showPinnedOnly ?? this.showPinnedOnly,
      showUrgentOnly: showUrgentOnly ?? this.showUrgentOnly,
    );
  }

  bool shouldShowPoll(Poll poll, String userId) {
    if (types.isNotEmpty && !types.contains(poll.type)) {
      return false;
    }

    if (showActiveOnly && !poll.isActive) {
      return false;
    }

    if (showClosedOnly && !poll.isClosed) {
      return false;
    }

    if (showUnvotedOnly && poll.hasUserVoted(userId)) {
      return false;
    }

    if (showPinnedOnly && !poll.isPinned) {
      return false;
    }

    if (showUrgentOnly && !poll.isUrgent) {
      return false;
    }

    return true;
  }
}
