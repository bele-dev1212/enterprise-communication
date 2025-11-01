import 'package:enterprise_communication_pro/enums/mention_enums.dart'
    as domain;
import 'package:enterprise_communication_pro/mentions/data/models/mention_user_model.dart'
    as domain;
import 'package:enterprise_communication_pro/mentions/domain/entities/mention.dart'
    as domain;

import '../../../enums/mention_enums.dart';
import '../../domain/entities/mention_user.dart' as domain;
import '../../domain/repositories/mention_repository.dart';
import '../datasources/mention_remote_data_source.dart';
import '../datasources/mention_local_data_source.dart';
import '../models/mention_model.dart'
    hide MentionType, MentionContext, MentionAction, MentionStatus;
import '../models/mention_user_model.dart';

class MentionRepositoryImpl implements MentionRepository {
  final MentionRemoteDataSource remoteDataSource;
  final MentionLocalDataSource localDataSource;
  final bool enableCaching;

  MentionRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    this.enableCaching = true,
  });

  // ============ MENTIONS CRUD OPERATIONS ============

  @override
  Future<List<domain.Mention>> getMentions({
    int page = 1,
    int limit = 20,
    bool unreadOnly = false,
    bool forceRefresh = false,
  }) async {
    try {
      // Try to get cached data first if not forcing refresh
      if (enableCaching && !forceRefresh) {
        final cachedMentions = await localDataSource.getCachedMentions();
        if (cachedMentions.isNotEmpty) {
          // Convert models to entities
          return cachedMentions
              .map((model) => _convertToEntity(model))
              .toList();
        }
      }

      // Fetch from remote data source
      final mentionModels = await remoteDataSource.getMentions(
        page: page,
        limit: limit,
        unreadOnly: unreadOnly,
      );

      // Cache the results
      if (enableCaching) {
        await localDataSource.cacheMentions(mentionModels);
      }

      // Convert to entities and return
      return mentionModels.map((model) => _convertToEntity(model)).toList();
    } catch (e) {
      // Fallback to cached data on error
      if (enableCaching) {
        try {
          final cachedMentions = await localDataSource.getCachedMentions();
          if (cachedMentions.isNotEmpty) {
            return cachedMentions
                .map((model) => _convertToEntity(model))
                .toList();
          }
        } catch (cacheError) {
          // Ignore cache errors and throw original error
        }
      }
      rethrow;
    }
  }

  @override
  Future<domain.Mention?> getMentionById(String mentionId) async {
    try {
      // For single mention, we need to fetch from remote
      // But first check if we have it cached
      if (enableCaching) {
        final cachedMentions = await localDataSource.getCachedMentions();
        final cachedMention = cachedMentions.firstWhere(
          (mention) => mention.id == mentionId,
          orElse: () => MentionModel.empty(),
        );

        if (cachedMention.isNotEmpty) {
          return _convertToEntity(cachedMention);
        }
      }

      // If not in cache, we'd need to fetch from API
      // Since our remote data source doesn't have get by ID,
      // we'll fetch all and find the specific one
      final mentions = await getMentions(limit: 100);
      return mentions.firstWhere(
        (mention) => mention.id == mentionId,
        orElse: () => domain.Mention.empty(),
      );
    } catch (e) {
      throw MentionRepositoryException('Failed to get mention: $e');
    }
  }

  @override
  Future<void> markAsRead(String mentionId) async {
    try {
      // Update remotely
      await remoteDataSource.markAsRead(mentionId);

      // Update local cache
      if (enableCaching) {
        final cachedMentions = await localDataSource.getCachedMentions();
        final updatedMentions = cachedMentions.map((mention) {
          if (mention.id == mentionId) {
            return mention.copyWith(isRead: true);
          }
          return mention;
        }).toList();

        await localDataSource.cacheMentions(updatedMentions);
      }
    } catch (e) {
      throw MentionRepositoryException('Failed to mark mention as read: $e');
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      // Update remotely
      await remoteDataSource.markAllAsRead();

      // Update local cache
      if (enableCaching) {
        final cachedMentions = await localDataSource.getCachedMentions();
        final updatedMentions = cachedMentions.map((mention) {
          return mention.copyWith(isRead: true);
        }).toList();

        await localDataSource.cacheMentions(updatedMentions);
      }
    } catch (e) {
      throw MentionRepositoryException(
        'Failed to mark all mentions as read: $e',
      );
    }
  }

  @override
  Future<void> deleteMention(String mentionId) async {
    try {
      // Delete remotely
      await remoteDataSource.deleteMention(mentionId);

      // Delete from local cache
      if (enableCaching) {
        await localDataSource.deleteCachedMention(mentionId);
      }
    } catch (e) {
      throw MentionRepositoryException('Failed to delete mention: $e');
    }
  }

  @override
  Future<void> clearAllMentions() async {
    try {
      // Clear local cache only (we don't want to delete from server)
      if (enableCaching) {
        await localDataSource.clearAllMentions();
      }
    } catch (e) {
      throw MentionRepositoryException('Failed to clear mentions: $e');
    }
  }

  // ============ USER SEARCH OPERATIONS ============

  @override
  Future<List<domain.MentionUser>> searchUsers(String query) async {
    try {
      // Try cache first for better performance
      if (enableCaching && query.isNotEmpty) {
        final cachedUsers = await localDataSource.getCachedUsers(query);
        if (cachedUsers.isNotEmpty) {
          return cachedUsers
              .map((model) => _convertUserToEntity(model))
              .toList();
        }
      }

      // Fetch from remote
      final userModels = await remoteDataSource.searchUsers(query);

      // Cache the results
      if (enableCaching && query.isNotEmpty) {
        await localDataSource.cacheUsers(query, userModels);
      }

      // Convert to entities and return
      return userModels.map((model) => _convertUserToEntity(model)).toList();
    } catch (e) {
      // Fallback to cached recent users for empty query
      if (query.isEmpty && enableCaching) {
        try {
          final recentUsers = await localDataSource.getRecentUsers();
          return recentUsers
              .map((model) => _convertUserToEntity(model))
              .toList();
        } catch (cacheError) {
          // Ignore cache errors
        }
      }
      throw MentionRepositoryException('Failed to search users: $e');
    }
  }

  @override
  Future<List<domain.MentionUser>> getRecentUsers() async {
    try {
      if (enableCaching) {
        final recentUsers = await localDataSource.getRecentUsers();
        return recentUsers.map((model) => _convertUserToEntity(model)).toList();
      }
      return [];
    } catch (e) {
      throw MentionRepositoryException('Failed to get recent users: $e');
    }
  }

  @override
  Future<void> cacheRecentUsers(List<domain.MentionUser> users) async {
    try {
      if (enableCaching) {
        final userModels = users
            .map(
              (user) => MentionUserModel(
                id: user.id,
                name: user.name,
                email: user.email,
                avatarUrl: user.avatarUrl,
                jobTitle: user.jobTitle,
                department: user.department,
                isActive: user.isActive,
                lastActive: user.lastActive,
                presence: _convertUserPresenceToModel(user.presence),
                roles: user.roles,
                phoneNumber: user.phoneNumber,
                createdAt: user.createdAt,
                updatedAt: user.updatedAt,
              ),
            )
            .toList();
        await localDataSource.cacheRecentUsers(userModels);
      }
    } catch (e) {
      throw MentionRepositoryException('Failed to cache recent users: $e');
    }
  }

  // ============ COUNT & STATISTICS OPERATIONS ============

  @override
  Future<int> getUnreadCount() async {
    try {
      // Try to get from remote first for accuracy
      try {
        return await remoteDataSource.getUnreadCount();
      } catch (remoteError) {
        // Fallback to local count if remote fails
        if (enableCaching) {
          final cachedMentions = await localDataSource.getCachedMentions();
          return cachedMentions.where((mention) => !mention.isRead).length;
        }
        rethrow;
      }
    } catch (e) {
      throw MentionRepositoryException('Failed to get unread count: $e');
    }
  }

  @override
  Future<Map<String, int>> getMentionStatistics() async {
    try {
      final cachedMentions = await localDataSource.getCachedMentions();

      final total = cachedMentions.length;
      final unread = cachedMentions.where((mention) => !mention.isRead).length;
      final urgent = cachedMentions.where((mention) => mention.isUrgent).length;

      // Count by type
      final byType = <String, int>{};
      for (final mention in cachedMentions) {
        final type = mention.type.toString();
        byType[type] = (byType[type] ?? 0) + 1;
      }

      return {'total': total, 'unread': unread, 'urgent': urgent, ...byType};
    } catch (e) {
      throw MentionRepositoryException('Failed to get mention statistics: $e');
    }
  }

  // ============ SYNC & CACHE MANAGEMENT ============

  @override
  Future<void> syncMentions() async {
    try {
      // Force refresh from remote and update cache
      final mentions = await getMentions(forceRefresh: true);

      // Update last sync time
      await localDataSource.setLastSyncTime(DateTime.now());

      // Cache the mentions
      if (enableCaching) {
        final mentionModels = mentions
            .map(
              (entity) => MentionModel(
                id: entity.id,
                messageId: entity.messageId,
                channelId: entity.channelId,
                channelName: entity.channelName,
                sender: MentionUserModel(
                  id: entity.sender.id,
                  name: entity.sender.name,
                  email: entity.sender.email,
                  avatarUrl: entity.sender.avatarUrl,
                  jobTitle: entity.sender.jobTitle,
                  department: entity.sender.department,
                  isActive: entity.sender.isActive,
                  lastActive: entity.sender.lastActive,
                  presence: _convertUserPresenceToModel(entity.sender.presence),
                  roles: entity.sender.roles,
                  phoneNumber: entity.sender.phoneNumber,
                  createdAt: entity.sender.createdAt,
                  updatedAt: entity.sender.updatedAt,
                ),
                mentionedUsers: entity.mentionedUsers
                    .map(
                      (user) => MentionUserModel(
                        id: user.id,
                        name: user.name,
                        email: user.email,
                        avatarUrl: user.avatarUrl,
                        jobTitle: user.jobTitle,
                        department: user.department,
                        isActive: user.isActive,
                        lastActive: user.lastActive,
                        presence: _convertUserPresenceToModel(user.presence),
                        roles: user.roles,
                        phoneNumber: user.phoneNumber,
                        createdAt: user.createdAt,
                        updatedAt: user.updatedAt,
                      ),
                    )
                    .toList(),
                messagePreview: entity.messagePreview,
                fullMessage: entity.fullMessage,
                type: _convertMentionTypeToModel(entity.type),
                context: _convertMentionContextToModel(entity.context),
                isRead: entity.isRead,
                isUrgent: entity.isUrgent,
                timestamp: entity.timestamp,
                readAt: entity.readAt,
                metadata: entity.metadata,
                availableActions: _convertMentionActionsToModel(
                  entity.availableActions,
                ),
                status: _convertMentionStatusToModel(entity.status),
              ),
            )
            .toList();
        await localDataSource.cacheMentions(mentionModels);
      }
    } catch (e) {
      throw MentionRepositoryException('Failed to sync mentions: $e');
    }
  }

  @override
  Future<bool> hasCachedData() async {
    try {
      return await localDataSource.hasCachedData();
    } catch (e) {
      throw MentionRepositoryException('Failed to check cached data: $e');
    }
  }

  @override
  Future<DateTime?> getLastSyncTime() async {
    try {
      return await localDataSource.getLastSyncTime();
    } catch (e) {
      throw MentionRepositoryException('Failed to get last sync time: $e');
    }
  }

  // ============ SETTINGS OPERATIONS ============

  @override
  Future<bool> getNotificationsEnabled() async {
    try {
      return await localDataSource.getNotificationsEnabled();
    } catch (e) {
      throw MentionRepositoryException(
        'Failed to get notification settings: $e',
      );
    }
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    try {
      await localDataSource.setNotificationsEnabled(enabled);
    } catch (e) {
      throw MentionRepositoryException(
        'Failed to set notification settings: $e',
      );
    }
  }

  @override
  Future<bool> getSoundEnabled() async {
    try {
      return await localDataSource.getSoundEnabled();
    } catch (e) {
      throw MentionRepositoryException('Failed to get sound settings: $e');
    }
  }

  @override
  Future<void> setSoundEnabled(bool enabled) async {
    try {
      await localDataSource.setSoundEnabled(enabled);
    } catch (e) {
      throw MentionRepositoryException('Failed to set sound settings: $e');
    }
  }

  @override
  Future<bool> getVibrationEnabled() async {
    try {
      return await localDataSource.getVibrationEnabled();
    } catch (e) {
      throw MentionRepositoryException('Failed to get vibration settings: $e');
    }
  }

  @override
  Future<void> setVibrationEnabled(bool enabled) async {
    try {
      await localDataSource.setVibrationEnabled(enabled);
    } catch (e) {
      throw MentionRepositoryException('Failed to set vibration settings: $e');
    }
  }

  // ============ BATCH OPERATIONS ============

  @override
  Future<void> markMultipleAsRead(List<String> mentionIds) async {
    try {
      // Mark each mention as read
      for (final mentionId in mentionIds) {
        await markAsRead(mentionId);
      }
    } catch (e) {
      throw MentionRepositoryException(
        'Failed to mark multiple mentions as read: $e',
      );
    }
  }

  @override
  Future<void> deleteMultipleMentions(List<String> mentionIds) async {
    try {
      // Delete each mention
      for (final mentionId in mentionIds) {
        await deleteMention(mentionId);
      }
    } catch (e) {
      throw MentionRepositoryException(
        'Failed to delete multiple mentions: $e',
      );
    }
  }

  // ============ HEALTH CHECK ============

  @override
  Future<bool> checkHealth() async {
    try {
      // Test remote connection
      await remoteDataSource.getUnreadCount();

      // Test local storage
      await localDataSource.hasCachedData();

      return true;
    } catch (e) {
      return false;
    }
  }

  // ============ HELPER METHODS FOR CONVERSION ============

  domain.Mention _convertToEntity(MentionModel model) {
    return domain.Mention(
      id: model.id,
      messageId: model.messageId,
      channelId: model.channelId,
      channelName: model.channelName,
      sender: _convertUserToEntity(model.sender),
      mentionedUsers: model.mentionedUsers.map(_convertUserToEntity).toList(),
      messagePreview: model.messagePreview,
      fullMessage: model.fullMessage,
      type: _convertMentionTypeToEntity(model.type as domain.MentionType),
      context: _convertMentionContextToEntity(
        model.context as domain.MentionContext,
      ),
      isRead: model.isRead,
      isUrgent: model.isUrgent,
      timestamp: model.timestamp,
      readAt: model.readAt,
      metadata: model.metadata,
      availableActions: _convertMentionActionsToEntity(
        model.availableActions.cast<domain.MentionAction>(),
      ),
      status: _convertMentionStatusToEntity(
        model.status as domain.MentionStatus,
      ),
    );
  }

  domain.MentionUser _convertUserToEntity(MentionUserModel model) {
    return domain.MentionUser(
      id: model.id,
      name: model.name,
      email: model.email,
      avatarUrl: model.avatarUrl,
      jobTitle: model.jobTitle,
      department: model.department,
      isActive: model.isActive,
      lastActive: model.lastActive,
      presence: _convertUserPresenceToEntity(model.presence),
      roles: model.roles,
      phoneNumber: model.phoneNumber,
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
      isAvailable: null,
    );
  }

  // UserPresence conversion
  UserPresence _convertUserPresenceToModel(domain.UserPresence presence) {
    switch (presence) {
      case domain.UserPresence.online:
        return UserPresence.online;
      case domain.UserPresence.away:
        return UserPresence.away;
      case domain.UserPresence.busy:
        return UserPresence.busy;
      case domain.UserPresence.doNotDisturb:
        return UserPresence.doNotDisturb;
      case domain.UserPresence.offline:
        return UserPresence.offline;
    }
  }

  domain.UserPresence _convertUserPresenceToEntity(UserPresence presence) {
    switch (presence) {
      case UserPresence.online:
        return domain.UserPresence.online;
      case UserPresence.away:
        return domain.UserPresence.away;
      case UserPresence.busy:
        return domain.UserPresence.busy;
      case UserPresence.doNotDisturb:
        return domain.UserPresence.doNotDisturb;
      case UserPresence.offline:
        return domain.UserPresence.offline;
    }
  }

  // MentionType conversion - from DOMAIN to MODEL
  MentionType _convertMentionTypeToModel(domain.MentionType type) {
    switch (type) {
      case domain.MentionType.direct:
        return MentionType.direct;
      case domain.MentionType.channel:
        return MentionType.channel;
      case domain.MentionType.group:
        return MentionType.group;
      case domain.MentionType.reply:
        return MentionType.reply;
      case domain.MentionType.thread:
        return MentionType.thread;
      case domain.MentionType.announcement:
        return MentionType.announcement;
      case domain.MentionType.system:
        return MentionType.system;
    }
  }

  domain.MentionType _convertMentionTypeToEntity(domain.MentionType type) {
    switch (type) {
      case domain.MentionType.direct:
        return domain.MentionType.direct;
      case domain.MentionType.channel:
        return domain.MentionType.channel;
      case domain.MentionType.group:
        return domain.MentionType.group;
      case domain.MentionType.reply:
        return domain.MentionType.reply;
      case domain.MentionType.thread:
        return domain.MentionType.thread;
      case domain.MentionType.announcement:
        return domain.MentionType.announcement;
      case domain.MentionType.system:
        return domain.MentionType.system;
    }
  }

  // MentionContext conversion
  MentionContext _convertMentionContextToModel(domain.MentionContext context) {
    switch (context) {
      case domain.MentionContext.message:
        return MentionContext.message;
      case domain.MentionContext.comment:
        return MentionContext.comment;
      case domain.MentionContext.task:
        return MentionContext.task;
      case domain.MentionContext.document:
        return MentionContext.document;
      case domain.MentionContext.meeting:
        return MentionContext.meeting;
      case domain.MentionContext.announcement:
        return MentionContext.announcement;
      case domain.MentionContext.poll:
        return MentionContext.poll;
      case domain.MentionContext.post:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  domain.MentionContext _convertMentionContextToEntity(MentionContext context) {
    switch (context) {
      case MentionContext.message:
        return domain.MentionContext.message;
      case MentionContext.comment:
        return domain.MentionContext.comment;
      case MentionContext.task:
        return domain.MentionContext.task;
      case MentionContext.document:
        return domain.MentionContext.document;
      case MentionContext.meeting:
        return domain.MentionContext.meeting;
      case MentionContext.announcement:
        return domain.MentionContext.announcement;
      case MentionContext.poll:
        return domain.MentionContext.poll;
      case domain.MentionContext.post:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  // MentionAction conversion
  List<MentionAction> _convertMentionActionsToModel(
    List<domain.MentionAction> actions,
  ) {
    return actions.map((action) {
      switch (action) {
        case domain.MentionAction.reply:
          return MentionAction.reply;
        case domain.MentionAction.markRead:
          return MentionAction.markRead;
        case domain.MentionAction.delete:
          return MentionAction.delete;
        case domain.MentionAction.react:
          return MentionAction.react;
        case domain.MentionAction.share:
          return MentionAction.share;
        case domain.MentionAction.pin:
          return MentionAction.pin;
        case domain.MentionAction.like:
          // TODO: Handle this case.
          throw UnimplementedError();
        case domain.MentionAction.markUnread:
          // TODO: Handle this case.
          throw UnimplementedError();
      }
    }).toList();
  }

  List<domain.MentionAction> _convertMentionActionsToEntity(
    List<MentionAction> actions,
  ) {
    return actions.map((action) {
      switch (action) {
        case MentionAction.reply:
          return domain.MentionAction.reply;
        case MentionAction.markRead:
          return domain.MentionAction.markRead;
        case MentionAction.delete:
          return domain.MentionAction.delete;
        case MentionAction.react:
          return domain.MentionAction.react;
        case MentionAction.share:
          return domain.MentionAction.share;
        case MentionAction.pin:
          return domain.MentionAction.pin;
        case domain.MentionAction.like:
          // TODO: Handle this case.
          throw UnimplementedError();
        case domain.MentionAction.markUnread:
          // TODO: Handle this case.
          throw UnimplementedError();
      }
    }).toList();
  }

  // MentionStatus conversion
  MentionStatus _convertMentionStatusToModel(domain.MentionStatus status) {
    switch (status) {
      case domain.MentionStatus.active:
        return MentionStatus.active;
      case domain.MentionStatus.archived:
        return MentionStatus.archived;
      case domain.MentionStatus.deleted:
        return MentionStatus.deleted;
      case domain.MentionStatus.muted:
        return MentionStatus.muted;
      case domain.MentionStatus.resolved:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }

  domain.MentionStatus _convertMentionStatusToEntity(MentionStatus status) {
    switch (status) {
      case MentionStatus.active:
        return domain.MentionStatus.active;
      case MentionStatus.archived:
        return domain.MentionStatus.archived;
      case MentionStatus.deleted:
        return domain.MentionStatus.deleted;
      case MentionStatus.muted:
        return domain.MentionStatus.muted;
      case domain.MentionStatus.resolved:
        // TODO: Handle this case.
        throw UnimplementedError();
    }
  }
}

class MentionRepositoryException implements Exception {
  final String message;
  final DateTime timestamp;
  final Object? originalException;

  MentionRepositoryException(this.message, {this.originalException})
    : timestamp = DateTime.now();

  @override
  String toString() => 'MentionRepositoryException: $message';
}
