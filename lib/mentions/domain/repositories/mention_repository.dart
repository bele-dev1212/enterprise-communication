import 'package:enterprise_communication_pro/enums/mention_enums.dart';

import '../entities/mention.dart';
import '../entities/mention_user.dart';

/// Contract for the Mention Repository that defines all the operations
/// that can be performed on mentions and user data.
///
/// This abstract class follows the Repository Pattern, providing a clean
/// abstraction between the domain layer and data layer.
abstract class MentionRepository {
  // ============ MENTIONS CRUD OPERATIONS ============

  /// Fetches a list of mentions with pagination support
  ///
  /// [page]: The page number to fetch (default: 1)
  /// [limit]: The number of mentions per page (default: 20)
  /// [unreadOnly]: Whether to fetch only unread mentions (default: false)
  /// [forceRefresh]: Whether to bypass cache and fetch from remote (default: false)
  ///
  /// Returns: A list of [Mention] entities
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<List<Mention>> getMentions({
    int page = 1,
    int limit = 20,
    bool unreadOnly = false,
    bool forceRefresh = false,
  });

  /// Fetches a specific mention by its ID
  ///
  /// [mentionId]: The unique identifier of the mention
  ///
  /// Returns: The [Mention] entity if found, null otherwise
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<Mention?> getMentionById(String mentionId);

  /// Marks a specific mention as read
  ///
  /// [mentionId]: The unique identifier of the mention to mark as read
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> markAsRead(String mentionId);

  /// Marks all mentions as read
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> markAllAsRead();

  /// Deletes a specific mention
  ///
  /// [mentionId]: The unique identifier of the mention to delete
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> deleteMention(String mentionId);

  /// Clears all cached mentions (local storage only)
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> clearAllMentions();

  // ============ USER SEARCH & MANAGEMENT OPERATIONS ============

  /// Searches for users based on a query string
  ///
  /// [query]: The search query (name, email, etc.)
  ///
  /// Returns: A list of [MentionUser] entities matching the query
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<List<MentionUser>> searchUsers(String query);

  /// Gets a list of recently interacted users for quick mention suggestions
  ///
  /// Returns: A list of [MentionUser] entities
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<List<MentionUser>> getRecentUsers();

  /// Caches a list of users as recently interacted for future suggestions
  ///
  /// [users]: The list of users to cache as recent
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> cacheRecentUsers(List<MentionUser> users);

  // ============ COUNT & STATISTICS OPERATIONS ============

  /// Gets the count of unread mentions
  ///
  /// Returns: The number of unread mentions
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<int> getUnreadCount();

  /// Gets various statistics about mentions
  ///
  /// Returns: A map containing statistics like total, unread, urgent counts,
  /// and counts by type
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<Map<String, int>> getMentionStatistics();

  // ============ SYNC & CACHE MANAGEMENT OPERATIONS ============

  /// Forces a sync of mentions from remote data source
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> syncMentions();

  /// Checks if there is cached data available
  ///
  /// Returns: true if cached data exists, false otherwise
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<bool> hasCachedData();

  /// Gets the timestamp of the last successful sync
  ///
  /// Returns: The [DateTime] of last sync, or null if never synced
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<DateTime?> getLastSyncTime();

  // ============ NOTIFICATION SETTINGS OPERATIONS ============

  /// Gets whether notifications are enabled for mentions
  ///
  /// Returns: true if notifications are enabled, false otherwise
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<bool> getNotificationsEnabled();

  /// Sets whether notifications are enabled for mentions
  ///
  /// [enabled]: true to enable notifications, false to disable
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> setNotificationsEnabled(bool enabled);

  /// Gets whether sound is enabled for mention notifications
  ///
  /// Returns: true if sound is enabled, false otherwise
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<bool> getSoundEnabled();

  /// Sets whether sound is enabled for mention notifications
  ///
  /// [enabled]: true to enable sound, false to disable
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> setSoundEnabled(bool enabled);

  /// Gets whether vibration is enabled for mention notifications
  ///
  /// Returns: true if vibration is enabled, false otherwise
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<bool> getVibrationEnabled();

  /// Sets whether vibration is enabled for mention notifications
  ///
  /// [enabled]: true to enable vibration, false to disable
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> setVibrationEnabled(bool enabled);

  // ============ BATCH OPERATIONS ============

  /// Marks multiple mentions as read in a single operation
  ///
  /// [mentionIds]: List of mention IDs to mark as read
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> markMultipleAsRead(List<String> mentionIds);

  /// Deletes multiple mentions in a single operation
  ///
  /// [mentionIds]: List of mention IDs to delete
  ///
  /// Throws: [MentionRepositoryException] if the operation fails
  Future<void> deleteMultipleMentions(List<String> mentionIds);

  // ============ HEALTH & MAINTENANCE OPERATIONS ============

  /// Performs a health check on both remote and local data sources
  ///
  /// Returns: true if both data sources are healthy, false otherwise
  Future<bool> checkHealth();
}

/// Custom exception for repository operations
class MentionRepositoryException implements Exception {
  final String message;
  final DateTime timestamp;
  final Object? originalException;

  MentionRepositoryException(this.message, {this.originalException})
    : timestamp = DateTime.now();

  @override
  String toString() {
    final buffer = StringBuffer('MentionRepositoryException: $message');

    if (originalException != null) {
      buffer.write(' (Original: $originalException)');
    }

    buffer.write(' at $timestamp');
    return buffer.toString();
  }

  /// Creates a copy of the exception with updated values
  MentionRepositoryException copyWith({
    String? message,
    Object? originalException,
  }) {
    return MentionRepositoryException(
      message ?? this.message,
      originalException: originalException ?? this.originalException,
    );
  }
}

/// Extension methods for common repository operations
extension MentionRepositoryExtensions on MentionRepository {
  /// Gets only unread mentions (convenience method)
  Future<List<Mention>> getUnreadMentions({int limit = 50}) async {
    return getMentions(unreadOnly: true, limit: limit);
  }

  /// Gets only urgent mentions (convenience method)
  Future<List<Mention>> getUrgentMentions({int limit = 20}) async {
    final allMentions = await getMentions(limit: 100);
    return allMentions.where((mention) => mention.isUrgent).toList();
  }

  /// Gets mentions by type (convenience method)
  Future<List<Mention>> getMentionsByType(
    MentionType type, {
    int limit = 20,
  }) async {
    final allMentions = await getMentions(limit: 100);
    return allMentions.where((mention) => mention.type == type).toList();
  }

  /// Checks if a specific mention exists
  Future<bool> mentionExists(String mentionId) async {
    try {
      final mention = await getMentionById(mentionId);
      return mention != null && mention.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Gets the percentage of read mentions
  Future<double> getReadPercentage() async {
    try {
      final stats = await getMentionStatistics();
      final total = stats['total'] ?? 0;
      final unread = stats['unread'] ?? 0;

      if (total == 0) return 0.0;

      final read = total - unread;
      return (read / total) * 100;
    } catch (e) {
      return 0.0;
    }
  }

  /// Toggles the read status of a mention
  Future<void> toggleReadStatus(String mentionId) async {
    final mention = await getMentionById(mentionId);
    if (mention != null) {
      if (mention.isRead) {
        // Currently read, mark as unread
        // Note: This might require additional implementation based on your API
        throw MentionRepositoryException(
          'Marking as unread is not supported in this implementation',
        );
      } else {
        // Currently unread, mark as read
        await markAsRead(mentionId);
      }
    }
  }

  /// Refreshes the mentions data (force sync)
  Future<List<Mention>> refreshMentions({
    int page = 1,
    int limit = 20,
    bool unreadOnly = false,
  }) async {
    return getMentions(
      page: page,
      limit: limit,
      unreadOnly: unreadOnly,
      forceRefresh: true,
    );
  }
}

/// Specialized repository for mention search operations
abstract class MentionSearchRepository {
  /// Searches mentions by content, sender, or channel
  Future<List<Mention>> searchMentions(String query, {int limit = 20});

  /// Searches mentions within a specific time range
  Future<List<Mention>> searchMentionsByDateRange(
    DateTime startDate,
    DateTime endDate, {
    int limit = 50,
  });

  /// Searches mentions by sender
  Future<List<Mention>> searchMentionsBySender(
    String senderId, {
    int limit = 20,
  });

  /// Searches mentions by channel
  Future<List<Mention>> searchMentionsByChannel(
    String channelId, {
    int limit = 20,
  });
}

/// Repository for mention analytics and reporting
abstract class MentionAnalyticsRepository {
  /// Gets daily mention statistics for a time period
  Future<Map<DateTime, int>> getDailyMentionStats(
    DateTime startDate,
    DateTime endDate,
  );

  /// Gets mention trends by type
  Future<Map<MentionType, int>> getMentionTypeTrends(
    DateTime startDate,
    DateTime endDate,
  );

  /// Gets user engagement statistics
  Future<Map<String, int>> getUserEngagementStats({int topUsers = 10});

  /// Gets channel activity statistics
  Future<Map<String, int>> getChannelActivityStats({int topChannels = 10});
}

/// Repository for mention preferences and user settings
abstract class MentionPreferencesRepository {
  /// Gets user's mention notification preferences
  Future<MentionNotificationPreferences> getNotificationPreferences();

  /// Updates user's mention notification preferences
  Future<void> updateNotificationPreferences(
    MentionNotificationPreferences preferences,
  );

  /// Gets user's mention filter settings
  Future<MentionFilterSettings> getFilterSettings();

  /// Updates user's mention filter settings
  Future<void> updateFilterSettings(MentionFilterSettings settings);
}

/// Data classes for preferences (could be in separate files)

class MentionNotificationPreferences {
  final bool enabled;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool previewEnabled;
  final List<String> quietHours; // e.g., ["22:00", "07:00"]
  final List<MentionType> mutedTypes;

  const MentionNotificationPreferences({
    this.enabled = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.previewEnabled = true,
    this.quietHours = const [],
    this.mutedTypes = const [],
  });

  MentionNotificationPreferences copyWith({
    bool? enabled,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? previewEnabled,
    List<String>? quietHours,
    List<MentionType>? mutedTypes,
  }) {
    return MentionNotificationPreferences(
      enabled: enabled ?? this.enabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      previewEnabled: previewEnabled ?? this.previewEnabled,
      quietHours: quietHours ?? this.quietHours,
      mutedTypes: mutedTypes ?? this.mutedTypes,
    );
  }
}

class MentionFilterSettings {
  final List<MentionType> visibleTypes;
  final List<String> mutedChannels;
  final List<String> mutedUsers;
  final bool showReadMentions;
  final bool showUrgentOnly;
  final String sortBy; // 'timestamp', 'priority', 'sender'

  const MentionFilterSettings({
    this.visibleTypes = const [],
    this.mutedChannels = const [],
    this.mutedUsers = const [],
    this.showReadMentions = true,
    this.showUrgentOnly = false,
    this.sortBy = 'timestamp',
  });

  MentionFilterSettings copyWith({
    List<MentionType>? visibleTypes,
    List<String>? mutedChannels,
    List<String>? mutedUsers,
    bool? showReadMentions,
    bool? showUrgentOnly,
    String? sortBy,
  }) {
    return MentionFilterSettings(
      visibleTypes: visibleTypes ?? this.visibleTypes,
      mutedChannels: mutedChannels ?? this.mutedChannels,
      mutedUsers: mutedUsers ?? this.mutedUsers,
      showReadMentions: showReadMentions ?? this.showReadMentions,
      showUrgentOnly: showUrgentOnly ?? this.showUrgentOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}
