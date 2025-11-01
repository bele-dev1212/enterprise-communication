import 'package:enterprise_communication_pro/enums/mention_enums.dart';

import '../entities/mention.dart';
import '../repositories/mention_repository.dart';

/// Input parameters for getting mentions
class GetMentionsParams {
  final int page;
  final int limit;
  final bool unreadOnly;
  final bool forceRefresh;

  const GetMentionsParams({
    this.page = 1,
    this.limit = 20,
    this.unreadOnly = false,
    this.forceRefresh = false,
  });

  GetMentionsParams copyWith({
    int? page,
    int? limit,
    bool? unreadOnly,
    bool? forceRefresh,
  }) {
    return GetMentionsParams(
      page: page ?? this.page,
      limit: limit ?? this.limit,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      forceRefresh: forceRefresh ?? this.forceRefresh,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is GetMentionsParams &&
        other.page == page &&
        other.limit == limit &&
        other.unreadOnly == unreadOnly &&
        other.forceRefresh == forceRefresh;
  }

  @override
  int get hashCode {
    return page.hashCode ^
        limit.hashCode ^
        unreadOnly.hashCode ^
        forceRefresh.hashCode;
  }

  @override
  String toString() {
    return 'GetMentionsParams(page: $page, limit: $limit, unreadOnly: $unreadOnly, forceRefresh: $forceRefresh)';
  }
}

/// Use case for retrieving mentions with various filtering and pagination options
///
/// This use case encapsulates the business logic for fetching mentions,
/// handling pagination, filtering, and caching strategies.
class GetMentionsUseCase {
  final MentionRepository _mentionRepository;

  const GetMentionsUseCase(this._mentionRepository);

  /// Executes the use case to fetch mentions based on the provided parameters
  ///
  /// [params]: The parameters controlling pagination, filtering, and caching
  ///
  /// Returns: A list of [Mention] entities matching the criteria
  /// Throws: [GetMentionsException] if the operation fails
  Future<List<Mention>> execute(GetMentionsParams params) async {
    try {
      // Validate parameters
      _validateParams(params);

      // Execute the repository call
      final mentions = await _mentionRepository.getMentions(
        page: params.page,
        limit: params.limit,
        unreadOnly: params.unreadOnly,
        forceRefresh: params.forceRefresh,
      );

      // Apply additional business logic if needed
      return _sortMentionsByPriority(mentions);
    } on MentionRepositoryException catch (e) {
      throw GetMentionsException(
        'Failed to fetch mentions: ${e.message}',
        originalException: e,
      );
    } catch (e) {
      throw GetMentionsException(
        'Unexpected error while fetching mentions: $e',
      );
    }
  }

  /// Convenience method to get mentions with default parameters
  Future<List<Mention>> call() async {
    return execute(const GetMentionsParams());
  }

  /// Gets only unread mentions (convenience method)
  Future<List<Mention>> getUnreadMentions({int limit = 50}) async {
    return execute(GetMentionsParams(unreadOnly: true, limit: limit));
  }

  /// Gets only urgent mentions (convenience method)
  Future<List<Mention>> getUrgentMentions({int limit = 20}) async {
    final allMentions = await execute(GetMentionsParams(limit: 100));
    return allMentions.where((mention) => mention.isUrgent).toList();
  }

  /// Gets mentions by type (convenience method)
  Future<List<Mention>> getMentionsByType(
    MentionType type, {
    int limit = 20,
  }) async {
    final allMentions = await execute(GetMentionsParams(limit: 100));
    return allMentions.where((mention) => mention.type == type).toList();
  }

  /// Refreshes mentions by forcing a remote fetch
  Future<List<Mention>> refreshMentions({
    int page = 1,
    int limit = 20,
    bool unreadOnly = false,
  }) async {
    return execute(
      GetMentionsParams(
        page: page,
        limit: limit,
        unreadOnly: unreadOnly,
        forceRefresh: true,
      ),
    );
  }

  // Private validation method
  void _validateParams(GetMentionsParams params) {
    if (params.page < 1) {
      throw GetMentionsException('Page number must be greater than 0');
    }

    if (params.limit < 1 || params.limit > 100) {
      throw GetMentionsException('Limit must be between 1 and 100');
    }
  }

  // Private method to sort mentions by business priority
  List<Mention> _sortMentionsByPriority(List<Mention> mentions) {
    // Sort by: urgent unread -> unread -> urgent read -> normal read
    mentions.sort((a, b) {
      // First by priority level (higher first)
      final priorityComparison = b.priority.compareTo(a.priority);
      if (priorityComparison != 0) return priorityComparison;

      // Then by timestamp (newer first)
      return b.timestamp.compareTo(a.timestamp);
    });

    return mentions;
  }
}

/// Custom exception for GetMentions use case
class GetMentionsException implements Exception {
  final String message;
  final DateTime timestamp;
  final Object? originalException;

  GetMentionsException(this.message, {this.originalException})
    : timestamp = DateTime.now();

  @override
  String toString() {
    final buffer = StringBuffer('GetMentionsException: $message');

    if (originalException != null) {
      buffer.write(' (Original: $originalException)');
    }

    buffer.write(' at $timestamp');
    return buffer.toString();
  }
}

/// Extension for common use case patterns
extension GetMentionsUseCaseExtensions on GetMentionsUseCase {
  /// Gets the first page of mentions with default settings
  Future<List<Mention>> getFirstPage() {
    return execute(const GetMentionsParams());
  }

  /// Gets the next page of mentions
  Future<List<Mention>> getNextPage(int currentPage, {int limit = 20}) {
    return execute(GetMentionsParams(page: currentPage + 1, limit: limit));
  }

  /// Checks if there are any unread mentions
  Future<bool> hasUnreadMentions() async {
    final unreadMentions = await getUnreadMentions(limit: 1);
    return unreadMentions.isNotEmpty;
  }

  /// Gets the total count of mentions (approximate from cache)
  Future<int> getTotalCount() async {
    final mentions = await execute(const GetMentionsParams(limit: 1000));
    return mentions.length;
  }
}
