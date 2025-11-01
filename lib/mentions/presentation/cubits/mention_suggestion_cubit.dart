import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/mention_user.dart';
import '../../domain/usecases/get_mention_suggestions_use_case.dart';

/// States for the MentionSuggestion Cubit
@immutable
abstract class MentionSuggestionState {
  const MentionSuggestionState();
}

/// Initial state when no search has been performed
class MentionSuggestionInitial extends MentionSuggestionState {
  const MentionSuggestionInitial();
}

/// Loading state when fetching suggestions
class MentionSuggestionLoading extends MentionSuggestionState {
  final String query;
  const MentionSuggestionLoading({required this.query});
}

/// Loaded state with user suggestions
class MentionSuggestionLoaded extends MentionSuggestionState {
  final List<MentionUser> suggestions;
  final String query;
  final bool isRecent;
  final DateTime timestamp;

  MentionSuggestionLoaded({
    required this.suggestions,
    required this.query,
    this.isRecent = false,
  }) : timestamp = DateTime.now();

  /// Helper method to check if suggestions are empty
  bool get isEmpty => suggestions.isEmpty;

  /// Helper method to get the number of suggestions
  int get count => suggestions.length;

  /// Create a copy with updated values
  MentionSuggestionLoaded copyWith({
    List<MentionUser>? suggestions,
    String? query,
    bool? isRecent,
  }) {
    return MentionSuggestionLoaded(
      suggestions: suggestions ?? this.suggestions,
      query: query ?? this.query,
      isRecent: isRecent ?? this.isRecent,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionSuggestionLoaded &&
        listEquals(other.suggestions, suggestions) &&
        other.query == query &&
        other.isRecent == isRecent;
  }

  @override
  int get hashCode {
    return suggestions.hashCode ^ query.hashCode ^ isRecent.hashCode;
  }

  @override
  String toString() {
    return 'MentionSuggestionLoaded(suggestions: ${suggestions.length}, query: "$query", isRecent: $isRecent)';
  }
}

/// Error state when suggestion search fails
class MentionSuggestionError extends MentionSuggestionState {
  final String message;
  final String query;
  final DateTime timestamp;
  final Object? originalError;

  MentionSuggestionError({
    required this.message,
    required this.query,
    this.originalError,
  }) : timestamp = DateTime.now();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionSuggestionError &&
        other.message == message &&
        other.query == query &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => message.hashCode ^ query.hashCode ^ timestamp.hashCode;

  @override
  String toString() {
    return 'MentionSuggestionError(message: $message, query: "$query", timestamp: $timestamp)';
  }
}

/// Cubit for managing mention user suggestions
class MentionSuggestionCubit extends Cubit<MentionSuggestionState> {
  final GetMentionSuggestionsUseCase _getSuggestionsUseCase;

  // Debouncing and search optimization
  static const Duration _debounceDuration = Duration(milliseconds: 300);
  String _lastQuery = '';
  DateTime? _lastSearchTime;
  bool _isSearching = false;

  // Caching for better performance
  final Map<String, List<MentionUser>> _searchCache = {};
  static const Duration _cacheDuration = Duration(minutes: 5);
  final Map<String, DateTime> _cacheTimestamps = {};

  MentionSuggestionCubit({
    required GetMentionSuggestionsUseCase getSuggestionsUseCase,
  }) : _getSuggestionsUseCase = getSuggestionsUseCase,
       super(const MentionSuggestionInitial());

  /// Searches for user suggestions based on query
  /// Includes debouncing and caching for performance
  Future<void> searchUsers(String query) async {
    if (_isSearching) return;

    final trimmedQuery = query.trim();
    _lastQuery = trimmedQuery;

    // Debounce search
    await Future.delayed(_debounceDuration);
    if (_lastQuery != trimmedQuery) return;

    _isSearching = true;

    // Handle empty query - show recent users
    if (trimmedQuery.isEmpty) {
      await _loadRecentSuggestions();
      _isSearching = false;
      return;
    }

    // Check cache first
    final cachedResults = _getCachedResults(trimmedQuery);
    if (cachedResults != null) {
      emit(
        MentionSuggestionLoaded(
          suggestions: cachedResults,
          query: trimmedQuery,
          isRecent: false,
        ),
      );
      _isSearching = false;
      return;
    }

    // Show loading state
    emit(MentionSuggestionLoading(query: trimmedQuery));

    try {
      final suggestions = await _getSuggestionsUseCase.execute(
        GetMentionSuggestionsParams.search(trimmedQuery),
      );

      // Cache the results
      _cacheResults(trimmedQuery, suggestions);

      _lastSearchTime = DateTime.now();
      _isSearching = false;

      emit(
        MentionSuggestionLoaded(
          suggestions: suggestions,
          query: trimmedQuery,
          isRecent: false,
        ),
      );
    } catch (e) {
      _isSearching = false;
      emit(
        MentionSuggestionError(
          message: 'Failed to search users: ${e.toString()}',
          query: trimmedQuery,
          originalError: e,
        ),
      );
    }
  }

  /// Loads recent user suggestions (when query is empty)
  Future<void> loadRecentSuggestions() async {
    if (_isSearching) return;

    _isSearching = true;
    _lastQuery = '';

    emit(const MentionSuggestionLoading(query: ''));

    try {
      final recentUsers = await _getSuggestionsUseCase.getRecentSuggestions();

      _lastSearchTime = DateTime.now();
      _isSearching = false;

      emit(
        MentionSuggestionLoaded(
          suggestions: recentUsers,
          query: '',
          isRecent: true,
        ),
      );
    } catch (e) {
      _isSearching = false;
      emit(
        MentionSuggestionError(
          message: 'Failed to load recent users: ${e.toString()}',
          query: '',
          originalError: e,
        ),
      );
    }
  }

  /// Loads quick suggestions with smart ranking
  Future<void> loadQuickSuggestions({String query = ''}) async {
    if (_isSearching) return;

    _isSearching = true;
    final currentQuery = query.trim();

    if (currentQuery.isEmpty) {
      await loadRecentSuggestions();
      return;
    }

    try {
      final suggestions = await _getSuggestionsUseCase.getQuickSuggestions(
        query: currentQuery,
        limit: 8, // Smaller limit for quick suggestions
        prioritizeOnline: true,
      );

      _isSearching = false;

      emit(
        MentionSuggestionLoaded(
          suggestions: suggestions,
          query: currentQuery,
          isRecent: false,
        ),
      );
    } catch (e) {
      _isSearching = false;
      // Don't show error for quick suggestions, just fall back to empty
      emit(
        MentionSuggestionLoaded(
          suggestions: [],
          query: currentQuery,
          isRecent: false,
        ),
      );
    }
  }

  /// Filters suggestions by department
  Future<void> filterByDepartment(String query, String department) async {
    if (_isSearching) return;

    _isSearching = true;
    emit(MentionSuggestionLoading(query: query));

    try {
      final suggestions = await _getSuggestionsUseCase
          .getSuggestionsByDepartment(query, department);

      _isSearching = false;

      emit(
        MentionSuggestionLoaded(
          suggestions: suggestions,
          query: query,
          isRecent: false,
        ),
      );
    } catch (e) {
      _isSearching = false;
      emit(
        MentionSuggestionError(
          message: 'Failed to filter by department: ${e.toString()}',
          query: query,
          originalError: e,
        ),
      );
    }
  }

  /// Excludes specific users from suggestions (e.g., current user)
  Future<void> excludeUsers(String query, List<String> userIds) async {
    if (_isSearching) return;

    _isSearching = true;

    if (query.isEmpty) {
      await _loadRecentSuggestions();
      return;
    }

    emit(MentionSuggestionLoading(query: query));

    try {
      final suggestions = await _getSuggestionsUseCase.getSearchSuggestions(
        query,
        excludeUsers: userIds,
      );

      _isSearching = false;

      emit(
        MentionSuggestionLoaded(
          suggestions: suggestions,
          query: query,
          isRecent: false,
        ),
      );
    } catch (e) {
      _isSearching = false;
      emit(
        MentionSuggestionError(
          message: 'Failed to search with exclusions: ${e.toString()}',
          query: query,
          originalError: e,
        ),
      );
    }
  }

  /// Pre-caches user data for better performance
  Future<void> preCacheUsers(List<MentionUser> users) async {
    try {
      await _getSuggestionsUseCase.preCacheRecentUsers(users);
    } catch (e) {
      // Silent failure for pre-caching
      print('Failed to pre-cache users: $e');
    }
  }

  /// Clears the current suggestions and resets to initial state
  void clearSuggestions() {
    if (_isSearching) return;
    emit(const MentionSuggestionInitial());
  }

  /// Retry the last search operation after an error
  Future<void> retry() async {
    if (state is MentionSuggestionError) {
      final errorState = state as MentionSuggestionError;
      await searchUsers(errorState.query);
    }
  }

  /// Gets the current search query
  String get currentQuery {
    if (state is MentionSuggestionLoading) {
      return (state as MentionSuggestionLoading).query;
    } else if (state is MentionSuggestionLoaded) {
      return (state as MentionSuggestionLoaded).query;
    } else if (state is MentionSuggestionError) {
      return (state as MentionSuggestionError).query;
    }
    return '';
  }

  /// Checks if currently searching
  bool get isSearching => _isSearching;

  /// Checks if current state has suggestions
  bool get hasSuggestions {
    return state is MentionSuggestionLoaded &&
        (state as MentionSuggestionLoaded).suggestions.isNotEmpty;
  }

  /// Gets the current suggestions list
  List<MentionUser> get currentSuggestions {
    if (state is MentionSuggestionLoaded) {
      return (state as MentionSuggestionLoaded).suggestions;
    }
    return [];
  }

  // Private method to load recent suggestions
  Future<void> _loadRecentSuggestions() async {
    emit(const MentionSuggestionLoading(query: ''));

    try {
      final recentUsers = await _getSuggestionsUseCase.getRecentSuggestions();

      emit(
        MentionSuggestionLoaded(
          suggestions: recentUsers,
          query: '',
          isRecent: true,
        ),
      );
    } catch (e) {
      emit(
        MentionSuggestionError(
          message: 'Failed to load recent users: ${e.toString()}',
          query: '',
          originalError: e,
        ),
      );
    }
  }

  // Private cache management methods
  List<MentionUser>? _getCachedResults(String query) {
    final cacheKey = query.toLowerCase();
    final timestamp = _cacheTimestamps[cacheKey];

    if (timestamp != null &&
        DateTime.now().difference(timestamp) < _cacheDuration &&
        _searchCache.containsKey(cacheKey)) {
      return _searchCache[cacheKey];
    }

    // Clear expired cache
    if (timestamp != null &&
        DateTime.now().difference(timestamp) >= _cacheDuration) {
      _searchCache.remove(cacheKey);
      _cacheTimestamps.remove(cacheKey);
    }

    return null;
  }

  void _cacheResults(String query, List<MentionUser> results) {
    final cacheKey = query.toLowerCase();
    _searchCache[cacheKey] = results;
    _cacheTimestamps[cacheKey] = DateTime.now();

    // Clean up old cache entries (keep only last 50)
    if (_searchCache.length > 50) {
      final sortedKeys = _cacheTimestamps.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));

      for (int i = 0; i < sortedKeys.length - 50; i++) {
        _searchCache.remove(sortedKeys[i].key);
        _cacheTimestamps.remove(sortedKeys[i].key);
      }
    }
  }

  @override
  Future<void> close() {
    _isSearching = false;
    _searchCache.clear();
    _cacheTimestamps.clear();
    return super.close();
  }
}

/// Extension for additional utility methods
extension MentionSuggestionCubitExtensions on MentionSuggestionCubit {
  /// Gets online users from current suggestions
  List<MentionUser> get onlineUsers {
    if (state is! MentionSuggestionLoaded) return [];

    final currentState = state as MentionSuggestionLoaded;
    return currentState.suggestions.where((user) => user.isAvailable).toList();
  }

  /// Gets users from a specific department
  List<MentionUser> getUsersByDepartment(String department) {
    if (state is! MentionSuggestionLoaded) return [];

    final currentState = state as MentionSuggestionLoaded;
    return currentState.suggestions
        .where((user) => user.department == department)
        .toList();
  }

  /// Finds a user by ID in current suggestions
  MentionUser? findUserById(String userId) {
    if (state is! MentionSuggestionLoaded) return null;

    final currentState = state as MentionSuggestionLoaded;
    try {
      return currentState.suggestions.firstWhere((user) => user.id == userId);
    } catch (e) {
      return null;
    }
  }

  /// Checks if a specific user is in current suggestions
  bool containsUser(String userId) {
    return findUserById(userId) != null;
  }

  /// Gets the top N suggestions (for limited display)
  List<MentionUser> getTopSuggestions(int count) {
    if (state is! MentionSuggestionLoaded) return [];

    final currentState = state as MentionSuggestionLoaded;
    return currentState.suggestions.take(count).toList();
  }
}
