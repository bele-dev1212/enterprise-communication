// User presence status enum

// Extension for presence display and utilities
import 'package:enterprise_communication_pro/mentions/data/models/mention_user_model.dart';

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

class MentionUser {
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

  const MentionUser({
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
    required isAvailable,
  });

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

  // Create a copy with updated values
  MentionUser copyWith({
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
    return MentionUser(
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
      isAvailable: null,
    );
  }

  // Equality check
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionUser &&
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
    return 'MentionUser(id: $id, name: $name, email: $email, presence: $presence, isActive: $isActive)';
  }

  // Empty user factory
  factory MentionUser.empty() {
    return MentionUser(
      id: '',
      name: 'Unknown User',
      email: '',
      isActive: false,
      presence: UserPresence.offline,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isAvailable: null,
    );
  }

  // Check if user is empty
  bool get isEmpty => id.isEmpty;

  // Check if user is not empty
  bool get isNotEmpty => id.isNotEmpty;

  // Create a user from minimal data (useful for testing)
  factory MentionUser.minimal({
    required String id,
    required String name,
    String? avatarUrl,
  }) {
    return MentionUser(
      id: id,
      name: name,
      email: '',
      avatarUrl: avatarUrl,
      isActive: true,
      presence: UserPresence.online,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isAvailable: null,
    );
  }

  // Convert to simple map for serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'jobTitle': jobTitle,
      'department': department,
      'isActive': isActive,
      'lastActive': lastActive?.toIso8601String(),
      'presence': _presenceToString(presence),
      'roles': roles,
      'phoneNumber': phoneNumber,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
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
}
