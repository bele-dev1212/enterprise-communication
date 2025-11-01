import 'package:enterprise_communication_pro/mentions/data/models/mention_model.dart';
import 'package:enterprise_communication_pro/mentions/data/models/mention_user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive/hive.dart';

abstract class MentionLocalDataSource {
  // Mention operations
  Future<List<MentionModel>> getCachedMentions();
  Future<void> cacheMentions(List<MentionModel> mentions);
  Future<void> cacheMention(MentionModel mention);
  Future<void> deleteCachedMention(String mentionId);
  Future<void> clearAllMentions();

  // User search cache operations
  Future<List<MentionUserModel>> getCachedUsers(String query);
  Future<void> cacheUsers(String query, List<MentionUserModel> users);
  Future<void> cacheRecentUsers(List<MentionUserModel> users);
  Future<List<MentionUserModel>> getRecentUsers();

  // Sync state operations
  Future<DateTime?> getLastSyncTime();
  Future<void> setLastSyncTime(DateTime time);
  Future<bool> hasCachedData();

  // Settings operations
  Future<bool> getNotificationsEnabled();
  Future<void> setNotificationsEnabled(bool enabled);
  Future<bool> getSoundEnabled();
  Future<void> setSoundEnabled(bool enabled);
  Future<bool> getVibrationEnabled();
  Future<void> setVibrationEnabled(bool enabled);
}

class MentionLocalDataSourceImpl implements MentionLocalDataSource {
  static const String _mentionBoxName = 'mentions';
  static const String _userCacheBoxName = 'user_cache';

  static const String _lastSyncKey = 'last_sync_time';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _soundEnabledKey = 'sound_enabled';
  static const String _vibrationEnabledKey = 'vibration_enabled';

  late final Box<MentionModel> _mentionBox;
  late final Box<Map<dynamic, dynamic>> _userCacheBox;
  late final SharedPreferences _prefs;

  bool _isInitialized = false;

  MentionLocalDataSourceImpl();

  Future<void> _init() async {
    if (!_isInitialized) {
      _prefs = await SharedPreferences.getInstance();

      // Initialize Hive boxes (make sure to register adapters in your app)
      if (!Hive.isBoxOpen(_mentionBoxName)) {
        _mentionBox = await Hive.openBox<MentionModel>(_mentionBoxName);
      } else {
        _mentionBox = Hive.box<MentionModel>(_mentionBoxName);
      }

      if (!Hive.isBoxOpen(_userCacheBoxName)) {
        _userCacheBox = await Hive.openBox<Map<dynamic, dynamic>>(
          _userCacheBoxName,
        );
      } else {
        _userCacheBox = Hive.box<Map<dynamic, dynamic>>(_userCacheBoxName);
      }

      _isInitialized = true;
    }
  }

  @override
  Future<List<MentionModel>> getCachedMentions() async {
    await _init();
    try {
      // Return mentions sorted by timestamp (newest first)
      final mentions = _mentionBox.values.toList();
      mentions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return mentions;
    } catch (e) {
      throw MentionLocalException('Failed to get cached mentions: $e');
    }
  }

  @override
  Future<void> cacheMentions(List<MentionModel> mentions) async {
    await _init();
    try {
      // Use individual put operations instead of batch
      for (final mention in mentions) {
        await _mentionBox.put(mention.id, mention);
      }

      await _updateLastSyncTime();
    } catch (e) {
      throw MentionLocalException('Failed to cache mentions: $e');
    }
  }

  @override
  Future<void> cacheMention(MentionModel mention) async {
    await _init();
    try {
      await _mentionBox.put(mention.id, mention);
    } catch (e) {
      throw MentionLocalException('Failed to cache mention: $e');
    }
  }

  @override
  Future<void> deleteCachedMention(String mentionId) async {
    await _init();
    try {
      await _mentionBox.delete(mentionId);
    } catch (e) {
      throw MentionLocalException('Failed to delete cached mention: $e');
    }
  }

  @override
  Future<void> clearAllMentions() async {
    await _init();
    try {
      await _mentionBox.clear();
      await _prefs.remove(_lastSyncKey);
    } catch (e) {
      throw MentionLocalException('Failed to clear mentions: $e');
    }
  }

  @override
  Future<List<MentionUserModel>> getCachedUsers(String query) async {
    await _init();
    try {
      final normalizedQuery = query.toLowerCase().trim();
      final cachedData = _userCacheBox.get(normalizedQuery);

      if (cachedData != null) {
        final usersList = cachedData['users'] as List<dynamic>;
        final cacheTime = DateTime.parse(cachedData['cached_at'] as String);
        final now = DateTime.now();

        // Return cached data if it's less than 1 hour old
        if (now.difference(cacheTime).inHours < 1) {
          return usersList.map((userJson) {
            return MentionUserModel.fromJson(
              Map<String, dynamic>.from(userJson as Map),
            );
          }).toList();
        } else {
          // Remove expired cache
          await _userCacheBox.delete(normalizedQuery);
        }
      }

      return [];
    } catch (e) {
      throw MentionLocalException('Failed to get cached users: $e');
    }
  }

  @override
  Future<void> cacheUsers(String query, List<MentionUserModel> users) async {
    await _init();
    try {
      final normalizedQuery = query.toLowerCase().trim();
      final cacheData = {
        'users': users.map((user) => user.toJson()).toList(),
        'cached_at': DateTime.now().toIso8601String(),
      };

      await _userCacheBox.put(normalizedQuery, cacheData);
    } catch (e) {
      throw MentionLocalException('Failed to cache users: $e');
    }
  }

  @override
  Future<void> cacheRecentUsers(List<MentionUserModel> users) async {
    await _init();
    try {
      final cacheData = {
        'users': users.map((user) => user.toJson()).toList(),
        'cached_at': DateTime.now().toIso8601String(),
      };

      await _userCacheBox.put('_recent_users', cacheData);
    } catch (e) {
      throw MentionLocalException('Failed to cache recent users: $e');
    }
  }

  @override
  Future<List<MentionUserModel>> getRecentUsers() async {
    await _init();
    try {
      final cachedData = _userCacheBox.get('_recent_users');

      if (cachedData != null) {
        final usersList = cachedData['users'] as List<dynamic>;
        return usersList.map((userJson) {
          return MentionUserModel.fromJson(
            Map<String, dynamic>.from(userJson as Map),
          );
        }).toList();
      }

      return [];
    } catch (e) {
      throw MentionLocalException('Failed to get recent users: $e');
    }
  }

  @override
  Future<DateTime?> getLastSyncTime() async {
    await _init();
    try {
      final timeString = _prefs.getString(_lastSyncKey);
      return timeString != null ? DateTime.parse(timeString) : null;
    } catch (e) {
      throw MentionLocalException('Failed to get last sync time: $e');
    }
  }

  @override
  Future<void> setLastSyncTime(DateTime time) async {
    await _init();
    try {
      await _prefs.setString(_lastSyncKey, time.toIso8601String());
    } catch (e) {
      throw MentionLocalException('Failed to set last sync time: $e');
    }
  }

  @override
  Future<bool> hasCachedData() async {
    await _init();
    try {
      return _mentionBox.isNotEmpty;
    } catch (e) {
      throw MentionLocalException('Failed to check cached data: $e');
    }
  }

  @override
  Future<bool> getNotificationsEnabled() async {
    await _init();
    return _prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    await _init();
    await _prefs.setBool(_notificationsEnabledKey, enabled);
  }

  @override
  Future<bool> getSoundEnabled() async {
    await _init();
    return _prefs.getBool(_soundEnabledKey) ?? true;
  }

  @override
  Future<void> setSoundEnabled(bool enabled) async {
    await _init();
    await _prefs.setBool(_soundEnabledKey, enabled);
  }

  @override
  Future<bool> getVibrationEnabled() async {
    await _init();
    return _prefs.getBool(_vibrationEnabledKey) ?? true;
  }

  @override
  Future<void> setVibrationEnabled(bool enabled) async {
    await _init();
    await _prefs.setBool(_vibrationEnabledKey, enabled);
  }

  Future<void> _updateLastSyncTime() async {
    await setLastSyncTime(DateTime.now());
  }
}

class MentionLocalException implements Exception {
  final String message;
  MentionLocalException(this.message);

  @override
  String toString() => 'MentionLocalException: $message';
}
