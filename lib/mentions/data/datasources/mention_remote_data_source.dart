import 'dart:convert';
import 'package:enterprise_communication_pro/mentions/data/models/mention_model.dart';
import 'package:enterprise_communication_pro/mentions/data/models/mention_user_model.dart';
import 'package:http/http.dart' as http;

abstract class MentionRemoteDataSource {
  Future<List<MentionModel>> getMentions({
    int page = 1,
    int limit = 20,
    bool unreadOnly = false,
  });

  Future<List<MentionUserModel>> searchUsers(String query);
  Future<void> markAsRead(String mentionId);
  Future<void> markAllAsRead();
  Future<void> deleteMention(String mentionId);
  Future<int> getUnreadCount();
}

class MentionRemoteDataSourceImpl implements MentionRemoteDataSource {
  final http.Client client;
  final String baseUrl;

  MentionRemoteDataSourceImpl({required this.client, required this.baseUrl});

  @override
  Future<List<MentionModel>> getMentions({
    int page = 1,
    int limit = 20,
    bool unreadOnly = false,
  }) async {
    try {
      final queryParams = {
        'page': page.toString(),
        'limit': limit.toString(),
        if (unreadOnly) 'unread_only': 'true',
      };

      final uri = Uri.parse(
        '$baseUrl/api/mentions',
      ).replace(queryParameters: queryParams);

      final response = await client.get(uri, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as Map<String, dynamic>;
        final mentionsList = jsonData['data'] as List<dynamic>;

        return mentionsList.map((mentionJson) {
          return MentionModel.fromJson(mentionJson as Map<String, dynamic>);
        }).toList();
      } else if (response.statusCode == 401) {
        throw MentionException('Authentication failed');
      } else {
        throw MentionException(
          'Failed to load mentions: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is MentionException) rethrow;
      throw MentionException('Network error: $e');
    }
  }

  @override
  Future<List<MentionUserModel>> searchUsers(String query) async {
    try {
      if (query.isEmpty) {
        return await _getRecentUsers();
      }

      final uri = Uri.parse(
        '$baseUrl/api/users/search',
      ).replace(queryParameters: {'q': query});

      final response = await client.get(uri, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as Map<String, dynamic>;
        final usersList = jsonData['data'] as List<dynamic>;

        return usersList.map((userJson) {
          return MentionUserModel.fromJson(userJson as Map<String, dynamic>);
        }).toList();
      } else {
        throw MentionException(
          'Failed to search users: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is MentionException) rethrow;
      throw MentionException('Search error: $e');
    }
  }

  @override
  Future<void> markAsRead(String mentionId) async {
    try {
      final uri = Uri.parse('$baseUrl/api/mentions/$mentionId/read');

      final response = await client.post(uri, headers: await _getHeaders());

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw MentionException(
          'Failed to mark as read: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is MentionException) rethrow;
      throw MentionException('Mark read error: $e');
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      final uri = Uri.parse('$baseUrl/api/mentions/read-all');

      final response = await client.post(uri, headers: await _getHeaders());

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw MentionException(
          'Failed to mark all as read: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is MentionException) rethrow;
      throw MentionException('Mark all read error: $e');
    }
  }

  @override
  Future<void> deleteMention(String mentionId) async {
    try {
      final uri = Uri.parse('$baseUrl/api/mentions/$mentionId');

      final response = await client.delete(uri, headers: await _getHeaders());

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw MentionException(
          'Failed to delete mention: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is MentionException) rethrow;
      throw MentionException('Delete error: $e');
    }
  }

  @override
  Future<int> getUnreadCount() async {
    try {
      final uri = Uri.parse('$baseUrl/api/mentions/unread-count');

      final response = await client.get(uri, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as Map<String, dynamic>;
        return jsonData['count'] as int;
      } else {
        throw MentionException(
          'Failed to get unread count: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is MentionException) rethrow;
      throw MentionException('Unread count error: $e');
    }
  }

  // Helper method to get recent/interacted users (for better UX)
  Future<List<MentionUserModel>> _getRecentUsers() async {
    try {
      final uri = Uri.parse('$baseUrl/api/users/recent');

      final response = await client.get(uri, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as Map<String, dynamic>;
        final usersList = jsonData['data'] as List<dynamic>;

        return usersList.map((userJson) {
          return MentionUserModel.fromJson(userJson as Map<String, dynamic>);
        }).toList();
      } else {
        return []; // Return empty list if endpoint not available
      }
    } catch (e) {
      return []; // Return empty list on error
    }
  }

  // Helper method for headers (add your auth token here)
  Future<Map<String, String>> _getHeaders() async {
    // TODO: Replace with your actual auth token retrieval
    final token = await _getAuthToken();

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };
  }

  // TODO: Implement your actual token retrieval logic
  Future<String> _getAuthToken() async {
    // Example: return your stored token from secure storage
    // return await SecureStorageService().getToken();
    return 'your-auth-token';
  }
}

class MentionException implements Exception {
  final String message;
  MentionException(this.message);

  @override
  String toString() => 'MentionException: $message';
}
