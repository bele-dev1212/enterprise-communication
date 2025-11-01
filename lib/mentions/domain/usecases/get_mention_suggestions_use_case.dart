import '../entities/mention_user.dart';
import '../repositories/mention_repository.dart';

/// Input parameters for getting mention suggestions
class GetMentionSuggestionsParams {
  final String query;
  final int limit;
  final bool includeRecent;
  final List<String>? excludeUsers;
  final List<String>? preferredUsers;

  const GetMentionSuggestionsParams({
    required this.query,
    this.limit = 10,
    this.includeRecent = true,
    this.excludeUsers,
    this.preferredUsers,
  });

  /// Factory constructor for empty query (recent users)
  factory GetMentionSuggestionsParams.recent({int limit = 10}) {
    return GetMentionSuggestionsParams(
      query: '',
      limit: limit,
      includeRecent: true,
    );
  }

  /// Factory constructor for search with query
  factory GetMentionSuggestionsParams.search(String query, {int limit = 10}) {
    return GetMentionSuggestionsParams(
      query: query,
      limit: limit,
      includeRecent: false,
    );
  }

  GetMentionSuggestionsParams copyWith({
    String? query,
    int? limit,
    bool? includeRecent,
    List<String>? excludeUsers,
    List<String>? preferredUsers,
  }) {
    return GetMentionSuggestionsParams(
      query: query ?? this.query,
      limit: limit ?? this.limit,
      includeRecent: includeRecent ?? this.includeRecent,
      excludeUsers: excludeUsers ?? this.excludeUsers,
      preferredUsers: preferredUsers ?? this.preferredUsers,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is GetMentionSuggestionsParams &&
        other.query == query &&
        other.limit == limit &&
        other.includeRecent == includeRecent &&
        _listEquals(other.excludeUsers, excludeUsers) &&
        _listEquals(other.preferredUsers, preferredUsers);
  }

  @override
  int get hashCode {
    return query.hashCode ^
        limit.hashCode ^
        includeRecent.hashCode ^
        (excludeUsers?.hashCode ?? 0) ^
        (preferredUsers?.hashCode ?? 0);
  }

  bool _listEquals(List<String>? list1, List<String>? list2) {
    if (list1 == null && list2 == null) return true;
    if (list1 == null || list2 == null) return false;
    if (list1.length != list2.length) return false;

    for (int i = 0; i < list1.length; i++) {
      if (list1[i] != list2[i]) return false;
    }

    return true;
  }

  @override
  String toString() {
    return 'GetMentionSuggestionsParams(query: "$query", limit: $limit, includeRecent: $includeRecent)';
  }
}

/// Use case for getting user suggestions for mentions
///
/// This use case handles the business logic for fetching user suggestions
/// based on search queries, recent interactions, and user preferences.
/// It implements smart ranking and filtering to provide the most relevant
/// suggestions for mentions.
class GetMentionSuggestionsUseCase {
  final MentionRepository _mentionRepository;

  const GetMentionSuggestionsUseCase(this._mentionRepository);

  /// Executes the use case to get mention suggestions based on the provided parameters
  ///
  /// [params]: The parameters controlling the suggestion query and filtering
  ///
  /// Returns: A list of [MentionUser] entities ranked by relevance
  /// Throws: [GetMentionSuggestionsException] if the operation fails
  Future<List<MentionUser>> execute(GetMentionSuggestionsParams params) async {
    try {
      // Validate parameters
      _validateParams(params);

      List<MentionUser> suggestions = [];

      if (params.query.isEmpty && params.includeRecent) {
        // Get recent users when query is empty
        suggestions = await _getRecentSuggestions(params);
      } else {
        // Search for users based on query
        suggestions = await _getSearchSuggestions(params);
      }

      // Apply business logic for ranking and filtering
      return _processSuggestions(suggestions, params);
    } on MentionRepositoryException catch (e) {
      throw GetMentionSuggestionsException(
        'Failed to get mention suggestions: ${e.message}',
        originalException: e,
        query: params.query,
      );
    } catch (e) {
      throw GetMentionSuggestionsException(
        'Unexpected error while getting mention suggestions: $e',
        query: params.query,
      );
    }
  }

  /// Convenience method to get suggestions with a query string
  Future<List<MentionUser>> call(String query) async {
    return execute(GetMentionSuggestionsParams.search(query));
  }

  /// Gets recent user suggestions (when query is empty)
  Future<List<MentionUser>> getRecentSuggestions({int limit = 10}) async {
    return execute(GetMentionSuggestionsParams.recent(limit: limit));
  }

  /// Gets search-based suggestions with advanced filtering
  Future<List<MentionUser>> getSearchSuggestions(
    String query, {
    int limit = 10,
    List<String>? excludeUsers,
  }) async {
    return execute(
      GetMentionSuggestionsParams(
        query: query,
        limit: limit,
        includeRecent: false,
        excludeUsers: excludeUsers,
      ),
    );
  }

  // Private method to get recent suggestions
  Future<List<MentionUser>> _getRecentSuggestions(
    GetMentionSuggestionsParams params,
  ) async {
    final recentUsers = await _mentionRepository.getRecentUsers();

    // If we have recent users, return them (limited)
    if (recentUsers.isNotEmpty) {
      return recentUsers.take(params.limit).toList();
    }

    // Fallback: if no recent users, return empty or consider other strategies
    return [];
  }

  // Private method to get search-based suggestions
  Future<List<MentionUser>> _getSearchSuggestions(
    GetMentionSuggestionsParams params,
  ) async {
    final searchResults = await _mentionRepository.searchUsers(params.query);
    return searchResults;
  }

  // Private method to process and rank suggestions
  List<MentionUser> _processSuggestions(
    List<MentionUser> suggestions,
    GetMentionSuggestionsParams params,
  ) {
    // Apply exclusions
    var processed = _applyExclusions(suggestions, params.excludeUsers);

    // Apply ranking based on business rules
    processed = _rankSuggestions(processed, params);

    // Apply limit
    return processed.take(params.limit).toList();
  }

  // Private method to apply user exclusions
  List<MentionUser> _applyExclusions(
    List<MentionUser> suggestions,
    List<String>? excludeUsers,
  ) {
    if (excludeUsers == null || excludeUsers.isEmpty) {
      return suggestions;
    }

    return suggestions.where((user) {
      return !excludeUsers.contains(user.id);
    }).toList();
  }

  // Private method to rank suggestions by relevance
  List<MentionUser> _rankSuggestions(
    List<MentionUser> suggestions,
    GetMentionSuggestionsParams params,
  ) {
    // Create a mutable copy
    final ranked = List<MentionUser>.from(suggestions);

    // Sort by multiple criteria
    ranked.sort((a, b) {
      // 1. Preferred users first (if specified)
      if (params.preferredUsers != null) {
        final aIsPreferred = params.preferredUsers!.contains(a.id);
        final bIsPreferred = params.preferredUsers!.contains(b.id);

        if (aIsPreferred && !bIsPreferred) return -1;
        if (!aIsPreferred && bIsPreferred) return 1;
      }

      // 2. Online users before offline users
      final aIsOnline = a.isAvailable;
      final bIsOnline = b.isAvailable;

      if (aIsOnline && !bIsOnline) return -1;
      if (!aIsOnline && bIsOnline) return 1;

      // 3. Active users before inactive users
      if (a.isActive && !b.isActive) return -1;
      if (!a.isActive && b.isActive) return 1;

      // 4. Name matching relevance (if query is provided)
      if (params.query.isNotEmpty) {
        final aNameMatch = _calculateNameMatchScore(a.name, params.query);
        final bNameMatch = _calculateNameMatchScore(b.name, params.query);

        final matchComparison = bNameMatch.compareTo(aNameMatch);
        if (matchComparison != 0) return matchComparison;
      }

      // 5. Recently active users first
      if (a.lastActive != null && b.lastActive != null) {
        return b.lastActive!.compareTo(a.lastActive!);
      } else if (a.lastActive != null) {
        return -1;
      } else if (b.lastActive != null) {
        return 1;
      }

      // 6. Alphabetical as final tiebreaker
      return a.name.compareTo(b.name);
    });

    return ranked;
  }

  // Private method to calculate name match score
  double _calculateNameMatchScore(String name, String query) {
    final lowerName = name.toLowerCase();
    final lowerQuery = query.toLowerCase();

    // Exact match gets highest score
    if (lowerName == lowerQuery) return 1.0;

    // Starts with query gets high score
    if (lowerName.startsWith(lowerQuery)) return 0.9;

    // Contains query gets medium score
    if (lowerName.contains(lowerQuery)) return 0.7;

    // Check individual words
    final nameWords = lowerName.split(' ');
    final queryWords = lowerQuery.split(' ');

    double wordScore = 0.0;
    for (final queryWord in queryWords) {
      for (final nameWord in nameWords) {
        if (nameWord.startsWith(queryWord)) {
          wordScore += 0.5;
        } else if (nameWord.contains(queryWord)) {
          wordScore += 0.3;
        }
      }
    }

    return wordScore / queryWords.length;
  }

  // Private validation method
  void _validateParams(GetMentionSuggestionsParams params) {
    if (params.limit < 1 || params.limit > 50) {
      throw GetMentionSuggestionsException('Limit must be between 1 and 50');
    }

    if (params.query.length > 100) {
      throw GetMentionSuggestionsException('Query too long');
    }
  }
}

/// Custom exception for GetMentionSuggestions use case
class GetMentionSuggestionsException implements Exception {
  final String message;
  final DateTime timestamp;
  final String? query;
  final Object? originalException;

  GetMentionSuggestionsException(
    this.message, {
    this.query,
    this.originalException,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    final buffer = StringBuffer('GetMentionSuggestionsException: $message');

    if (query != null) {
      buffer.write(' (Query: "$query")');
    }

    if (originalException != null) {
      buffer.write(' (Original: $originalException)');
    }

    buffer.write(' at $timestamp');
    return buffer.toString();
  }
}

/// Extension for advanced suggestion features
extension GetMentionSuggestionsUseCaseExtensions
    on GetMentionSuggestionsUseCase {
  /// Gets suggestions with department filtering
  Future<List<MentionUser>> getSuggestionsByDepartment(
    String query,
    String department, {
    int limit = 10,
  }) async {
    final allSuggestions = await execute(
      GetMentionSuggestionsParams.search(
        query,
        limit: 100, // Get more to filter
      ),
    );

    return allSuggestions
        .where((user) => user.department == department)
        .take(limit)
        .toList();
  }

  /// Gets suggestions excluding current user
  Future<List<MentionUser>> getSuggestionsExcludingSelf(
    String query,
    String currentUserId, {
    int limit = 10,
  }) async {
    return execute(
      GetMentionSuggestionsParams(
        query: query,
        limit: limit,
        excludeUsers: [currentUserId],
      ),
    );
  }

  /// Pre-caches recent users for faster initial loading
  Future<void> preCacheRecentUsers(List<MentionUser> users) async {
    try {
      await _mentionRepository.cacheRecentUsers(users);
    } catch (e) {
      // Log but don't throw for pre-caching failures
      print('Failed to pre-cache recent users: $e');
    }
  }

  /// Gets quick suggestions for @mentions with smart ranking
  Future<List<MentionUser>> getQuickSuggestions({
    String query = '',
    int limit = 5,
    bool prioritizeOnline = true,
  }) async {
    final params = GetMentionSuggestionsParams(
      query: query,
      limit: limit,
      includeRecent: query.isEmpty,
    );

    var suggestions = await execute(params);

    if (prioritizeOnline) {
      suggestions.sort((a, b) {
        if (a.isAvailable && !b.isAvailable) return -1;
        if (!a.isAvailable && b.isAvailable) return 1;
        return 0;
      });
    }

    return suggestions;
  }
}
