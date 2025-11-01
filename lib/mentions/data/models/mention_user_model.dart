class MentionUserModel {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final String? jobTitle;
  final String? department;
  final bool isActive;
  final DateTime? lastActive;
  final UserPresence presence;
  final List<String>? roles;
  final String? phoneNumber;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MentionUserModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.jobTitle,
    this.department,
    this.isActive = true,
    this.lastActive,
    this.presence = UserPresence.offline,
    this.roles,
    this.phoneNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert JSON to MentionUserModel
  factory MentionUserModel.fromJson(Map<String, dynamic> json) {
    return MentionUserModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      name:
          json['name'] as String? ??
          json['displayName'] as String? ??
          'Unknown User',
      email: json['email'] as String? ?? '',
      avatarUrl:
          json['avatarUrl'] as String? ??
          json['avatar'] as String? ??
          json['profilePicture'] as String?,
      jobTitle:
          json['jobTitle'] as String? ??
          json['title'] as String? ??
          json['position'] as String?,
      department:
          json['department'] as String? ??
          json['team'] as String? ??
          json['unit'] as String?,
      isActive: json['isActive'] as bool? ?? json['active'] as bool? ?? true,
      lastActive: json['lastActive'] != null
          ? DateTime.parse(json['lastActive'] as String)
          : json['lastSeen'] != null
          ? DateTime.parse(json['lastSeen'] as String)
          : null,
      presence: _parsePresence(
        json['presence'] as String? ?? json['status'] as String?,
      ),
      roles: json['roles'] != null
          ? List<String>.from(json['roles'] as List<dynamic>)
          : json['permissions'] != null
          ? List<String>.from(json['permissions'] as List<dynamic>)
          : null,
      phoneNumber:
          json['phoneNumber'] as String? ??
          json['phone'] as String? ??
          json['mobile'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }

  // Convert MentionUserModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (jobTitle != null) 'jobTitle': jobTitle,
      if (department != null) 'department': department,
      'isActive': isActive,
      if (lastActive != null) 'lastActive': lastActive!.toIso8601String(),
      'presence': _presenceToString(presence),
      if (roles != null) 'roles': roles,
      if (phoneNumber != null) 'phoneNumber': phoneNumber,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // Create a copy with updated values
  MentionUserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarUrl,
    String? jobTitle,
    String? department,
    bool? isActive,
    DateTime? lastActive,
    UserPresence? presence,
    List<String>? roles,
    String? phoneNumber,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MentionUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      jobTitle: jobTitle ?? this.jobTitle,
      department: department ?? this.department,
      isActive: isActive ?? this.isActive,
      lastActive: lastActive ?? this.lastActive,
      presence: presence ?? this.presence,
      roles: roles ?? this.roles,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper method to parse presence from string
  static UserPresence _parsePresence(String? presence) {
    switch (presence?.toLowerCase()) {
      case 'online':
        return UserPresence.online;
      case 'away':
        return UserPresence.away;
      case 'busy':
        return UserPresence.busy;
      case 'offline':
        return UserPresence.offline;
      case 'dnd':
        return UserPresence.doNotDisturb;
      default:
        return UserPresence.offline;
    }
  }

  // Helper method to convert presence to string
  static String _presenceToString(UserPresence presence) {
    switch (presence) {
      case UserPresence.online:
        return 'online';
      case UserPresence.away:
        return 'away';
      case UserPresence.busy:
        return 'busy';
      case UserPresence.doNotDisturb:
        return 'dnd';
      case UserPresence.offline:
        return 'offline';
    }
  }

  // Get display name (first name or full name)
  String get displayName {
    final names = name.split(' ');
    return names.isNotEmpty ? names.first : name;
  }

  // Get initials for avatar placeholder
  String get initials {
    final names = name.split(' ');
    if (names.length >= 2) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      return name.substring(0, 1).toUpperCase();
    }
    return '?';
  }

  // Check if user is currently available
  bool get isAvailable {
    return presence == UserPresence.online && isActive;
  }

  // Get formatted last active time
  String get lastActiveFormatted {
    if (lastActive == null) return 'Never';

    final now = DateTime.now();
    final difference = now.difference(lastActive!);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${lastActive!.day}/${lastActive!.month}/${lastActive!.year}';
  }

  // Equality check
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionUserModel &&
        other.id == id &&
        other.name == name &&
        other.email == email;
  }

  @override
  int get hashCode {
    return id.hashCode ^ name.hashCode ^ email.hashCode;
  }

  // String representation
  @override
  String toString() {
    return 'MentionUserModel(id: $id, name: $name, email: $email, presence: $presence, isActive: $isActive)';
  }

  // Empty user factory
  factory MentionUserModel.empty() {
    return MentionUserModel(
      id: '',
      name: 'Unknown User',
      email: '',
      isActive: false,
      presence: UserPresence.offline,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Check if user is empty
  bool get isEmpty => id.isEmpty;

  // Check if user is not empty
  bool get isNotEmpty => id.isNotEmpty;

  // Create a user from minimal data (useful for testing)
  factory MentionUserModel.minimal({
    required String id,
    required String name,
    String? avatarUrl,
  }) {
    return MentionUserModel(
      id: id,
      name: name,
      email: '',
      avatarUrl: avatarUrl,
      isActive: true,
      presence: UserPresence.online,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}

// User presence status enum
enum UserPresence { online, away, busy, doNotDisturb, offline }

// Extension for presence display
extension UserPresenceExtension on UserPresence {
  String get displayName {
    switch (this) {
      case UserPresence.online:
        return 'Online';
      case UserPresence.away:
        return 'Away';
      case UserPresence.busy:
        return 'Busy';
      case UserPresence.doNotDisturb:
        return 'Do Not Disturb';
      case UserPresence.offline:
        return 'Offline';
    }
  }

  String get emoji {
    switch (this) {
      case UserPresence.online:
        return '🟢';
      case UserPresence.away:
        return '🟡';
      case UserPresence.busy:
        return '🔴';
      case UserPresence.doNotDisturb:
        return '⛔';
      case UserPresence.offline:
        return '⚫';
    }
  }

  bool get isOnline {
    return this == UserPresence.online;
  }

  bool get canDisturb {
    return this == UserPresence.online || this == UserPresence.away;
  }
}
