import 'package:flutter/material.dart';

class UserModel {
  final String id;
  final String email;
  final String name;
  final String? profileImage;
  final String department;
  final String position;
  final bool isOnline;
  final DateTime lastSeen;
  final String status;
  final String phone;
  final String location;
  final List<String> skills;
  final Map<String, String> preferences;
  final String language;
  final List<String> teams;
  final String role; // admin, moderator, user
  final String? imageUrl;
  final bool? isSuspended;

  // Add admin-specific properties
  final List<String> permissions;
  final DateTime? createdAt;
  final DateTime? lastActive;
  final Map<String, dynamic> adminPreferences;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.profileImage,
    required this.department,
    required this.position,
    required this.isOnline,
    required this.lastSeen,
    required this.imageUrl,
    this.status = 'Available',
    this.phone = '',
    this.location = '',
    this.skills = const [],
    this.preferences = const {},
    this.language = 'en',
    this.teams = const [],
    this.role = 'user',
    this.isSuspended,
    // Initialize new properties
    this.permissions = const [],
    this.createdAt,
    this.lastActive,
    this.adminPreferences = const {},
    required bool isAdmin,
    required bool isActive,
  });

  // 🔧 ENHANCED: Add admin utility getters
  bool get isAdmin => role == 'admin' || role == 'super_admin';
  bool get isModerator => role == 'moderator' || isAdmin;
  bool get isSuperAdmin => role == 'super_admin';

  // Permission-based access control
  bool get canManageUsers => isAdmin || permissions.contains('manage_users');
  bool get canManageChats => isAdmin || permissions.contains('manage_chats');
  bool get canViewAnalytics =>
      isAdmin || permissions.contains('view_analytics');
  bool get canManageReports =>
      isAdmin || permissions.contains('manage_reports');
  bool get canManageSettings =>
      isAdmin || permissions.contains('manage_settings');
  bool get canModerateContent =>
      isModerator || permissions.contains('moderate_content');
  bool get canAccessAdminDashboard =>
      isAdmin || permissions.contains('access_admin_dashboard');

  // ✅ ADDED: Task management permissions
  bool get canManageTasks =>
      isAdmin ||
      isModerator ||
      permissions.contains('manage_tasks') ||
      permissions.contains('create_tasks');

  // Get user level for UI display
  String get displayRole {
    switch (role) {
      case 'super_admin':
        return 'Super Administrator';
      case 'admin':
        return 'Administrator';
      case 'moderator':
        return 'Moderator';
      default:
        return 'User';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'profileImage': profileImage,
      'department': department,
      'position': position,
      'isOnline': isOnline,
      'isSuspended': isSuspended,
      'lastSeen': lastSeen.millisecondsSinceEpoch,
      'status': status,
      'phone': phone,
      'location': location,
      'skills': skills,
      'preferences': preferences,
      'language': language,
      'teams': teams,
      'role': role,
      // Add new properties to map
      'permissions': permissions,
      'createdAt': createdAt?.millisecondsSinceEpoch,
      'lastActive': lastActive?.millisecondsSinceEpoch,
      'adminPreferences': adminPreferences,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      imageUrl: map['imageUrl'],
      email: map['email'],
      name: map['name'],
      profileImage: map['profileImage'],
      department: map['department'],
      position: map['position'],
      isOnline: map['isOnline'],
      isSuspended: map['isSuspended'],
      lastSeen: DateTime.fromMillisecondsSinceEpoch(map['lastSeen']),
      status: map['status'],
      phone: map['phone'] ?? '',
      location: map['location'] ?? '',
      skills: List<String>.from(map['skills'] ?? []),
      preferences: Map<String, String>.from(map['preferences'] ?? {}),
      language: map['language'] ?? 'en',
      teams: List<String>.from(map['teams'] ?? []),
      role: map['role'] ?? 'user',
      // Initialize new properties from map
      permissions: List<String>.from(map['permissions'] ?? []),
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : null,
      lastActive: map['lastActive'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastActive'])
          : null,
      adminPreferences: Map<String, dynamic>.from(
        map['adminPreferences'] ?? {},
      ),
      isAdmin: map['isAdmin'] ?? false, // ← Provide default value
      isActive: map['isActive'] ?? true,
    );
  }

  UserModel copyWith({
    String? status,
    bool? isOnline,
    String? profileImage,
    String? language,
    List<String>? permissions,
    DateTime? lastActive,
    Map<String, dynamic>? adminPreferences,
    required dynamic isActive,
  }) {
    return UserModel(
      id: id,
      email: email,
      imageUrl: imageUrl,
      name: name,
      profileImage: profileImage ?? this.profileImage,
      department: department,
      position: position,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen,
      status: status ?? this.status,
      phone: phone,
      location: location,
      skills: skills,
      preferences: preferences,
      language: language ?? this.language,
      teams: teams,
      role: role,
      isSuspended: isSuspended,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt,
      lastActive: lastActive ?? this.lastActive,
      adminPreferences: adminPreferences ?? this.adminPreferences,
      isAdmin: isAdmin ?? this.isAdmin, // ← FIXED
      isActive: isActive ?? this.isActive,
    );
  }

  // 🔧 NEW: Check specific permission
  bool hasPermission(String permission) {
    return isAdmin || permissions.contains(permission);
  }

  // 🔧 NEW: Check multiple permissions
  bool hasAllPermissions(List<String> requiredPermissions) {
    if (isAdmin) return true;
    return requiredPermissions.every(permissions.contains);
  }

  // 🔧 NEW: Check any permission
  bool hasAnyPermission(List<String> requiredPermissions) {
    if (isAdmin) return true;
    return requiredPermissions.any(permissions.contains);
  }

  // 🔧 NEW: Get user avatar with role badge color
  Color get roleColor {
    switch (role) {
      case 'super_admin':
        return Colors.red;
      case 'admin':
        return Colors.orange;
      case 'moderator':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }

  // 🔧 NEW: Get user badge icon
  IconData get roleIcon {
    switch (role) {
      case 'super_admin':
        return Icons.security;
      case 'admin':
        return Icons.admin_panel_settings;
      case 'moderator':
        return Icons.verified_user;
      default:
        return Icons.person;
    }
  }
}

extension on UserModel {
  get isActive => null;
}
