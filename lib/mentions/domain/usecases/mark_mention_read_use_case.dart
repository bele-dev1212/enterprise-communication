import '../repositories/mention_repository.dart';

/// Input parameters for marking a mention as read
class MarkMentionReadParams {
  final String mentionId;
  final bool markAll;
  final List<String>? mentionIds;

  const MarkMentionReadParams({
    required this.mentionId,
    this.markAll = false,
    this.mentionIds,
  }) : assert(
         !markAll || mentionIds == null,
         'Cannot provide mentionIds when markAll is true',
       );

  /// Factory constructor for marking a single mention
  factory MarkMentionReadParams.single(String mentionId) {
    return MarkMentionReadParams(mentionId: mentionId);
  }

  /// Factory constructor for marking multiple mentions
  factory MarkMentionReadParams.multiple(List<String> mentionIds) {
    return MarkMentionReadParams(
      mentionId: mentionIds.first, // Main ID for primary operation
      mentionIds: mentionIds,
    );
  }

  /// Factory constructor for marking all mentions
  factory MarkMentionReadParams.all() {
    return MarkMentionReadParams(
      mentionId: 'all', // Special identifier for all mentions
      markAll: true,
    );
  }

  MarkMentionReadParams copyWith({
    String? mentionId,
    bool? markAll,
    List<String>? mentionIds,
  }) {
    return MarkMentionReadParams(
      mentionId: mentionId ?? this.mentionId,
      markAll: markAll ?? this.markAll,
      mentionIds: mentionIds ?? this.mentionIds,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MarkMentionReadParams &&
        other.mentionId == mentionId &&
        other.markAll == markAll &&
        _listEquals(other.mentionIds, mentionIds);
  }

  @override
  int get hashCode {
    return mentionId.hashCode ^ markAll.hashCode ^ (mentionIds?.hashCode ?? 0);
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
    if (markAll) {
      return 'MarkMentionReadParams(markAll: true)';
    } else if (mentionIds != null) {
      return 'MarkMentionReadParams(multiple: ${mentionIds!.length} mentions)';
    } else {
      return 'MarkMentionReadParams(single: $mentionId)';
    }
  }
}

/// Use case for marking mentions as read
///
/// This use case handles the business logic for marking single mentions,
/// multiple mentions, or all mentions as read. It ensures proper validation
/// and error handling for different marking scenarios.
class MarkMentionReadUseCase {
  final MentionRepository _mentionRepository;

  const MarkMentionReadUseCase(this._mentionRepository);

  /// Executes the use case to mark mentions as read based on the provided parameters
  ///
  /// [params]: The parameters specifying which mentions to mark as read
  ///
  /// Throws: [MarkMentionReadException] if the operation fails
  Future<void> execute(MarkMentionReadParams params) async {
    try {
      // Validate parameters
      _validateParams(params);

      // Execute the appropriate marking operation
      if (params.markAll) {
        await _markAllAsRead();
      } else if (params.mentionIds != null && params.mentionIds!.length > 1) {
        await _markMultipleAsRead(params.mentionIds!);
      } else {
        await _markSingleAsRead(params.mentionId);
      }

      // Additional business logic could be added here
      // e.g., analytics tracking, notification updates, etc.
    } on MentionRepositoryException catch (e) {
      throw MarkMentionReadException(
        'Failed to mark mention as read: ${e.message}',
        originalException: e,
        mentionId: params.mentionId,
      );
    } catch (e) {
      throw MarkMentionReadException(
        'Unexpected error while marking mention as read: $e',
        mentionId: params.mentionId,
      );
    }
  }

  /// Convenience method to mark a single mention as read
  Future<void> call(String mentionId) async {
    return execute(MarkMentionReadParams.single(mentionId));
  }

  /// Marks a single mention as read
  Future<void> markSingleAsRead(String mentionId) async {
    return execute(MarkMentionReadParams.single(mentionId));
  }

  /// Marks multiple mentions as read
  Future<void> markMultipleAsRead(List<String> mentionIds) async {
    return execute(MarkMentionReadParams.multiple(mentionIds));
  }

  /// Marks all mentions as read
  Future<void> markAllAsRead() async {
    return execute(MarkMentionReadParams.all());
  }

  // Private method to mark a single mention
  Future<void> _markSingleAsRead(String mentionId) async {
    // Additional validation could be added here
    if (mentionId.isEmpty) {
      throw MarkMentionReadException(
        'Invalid mention ID',
        mentionId: mentionId,
      );
    }

    await _mentionRepository.markAsRead(mentionId);
  }

  // Private method to mark multiple mentions
  Future<void> _markMultipleAsRead(List<String> mentionIds) async {
    if (mentionIds.isEmpty) {
      throw MarkMentionReadException('No mention IDs provided');
    }

    // Remove duplicates and validate
    final uniqueIds = mentionIds.toSet().toList();

    if (uniqueIds.length != mentionIds.length) {
      // Log duplicate IDs if needed
    }

    await _mentionRepository.markMultipleAsRead(uniqueIds);
  }

  // Private method to mark all mentions
  Future<void> _markAllAsRead() async {
    await _mentionRepository.markAllAsRead();
  }

  // Private validation method
  void _validateParams(MarkMentionReadParams params) {
    if (!params.markAll && params.mentionId.isEmpty) {
      throw MarkMentionReadException('Mention ID cannot be empty');
    }

    if (params.mentionIds != null && params.mentionIds!.isEmpty) {
      throw MarkMentionReadException('Mention IDs list cannot be empty');
    }

    // Validate that we're not mixing single and multiple operations incorrectly
    if (params.markAll && params.mentionIds != null) {
      throw MarkMentionReadException(
        'Cannot specify mentionIds when markAll is true',
      );
    }
  }
}

/// Custom exception for MarkMentionRead use case
class MarkMentionReadException implements Exception {
  final String message;
  final DateTime timestamp;
  final String? mentionId;
  final Object? originalException;

  MarkMentionReadException(
    this.message, {
    this.mentionId,
    this.originalException,
  }) : timestamp = DateTime.now();

  @override
  String toString() {
    final buffer = StringBuffer('MarkMentionReadException: $message');

    if (mentionId != null) {
      buffer.write(' (Mention ID: $mentionId)');
    }

    if (originalException != null) {
      buffer.write(' (Original: $originalException)');
    }

    buffer.write(' at $timestamp');
    return buffer.toString();
  }

  /// Whether this exception is for a specific mention
  bool get isForSpecificMention => mentionId != null && mentionId != 'all';

  /// Whether this exception is for the "mark all" operation
  bool get isForMarkAll => mentionId == 'all';
}

/// Extension for batch operations and analytics
extension MarkMentionReadUseCaseExtensions on MarkMentionReadUseCase {
  /// Marks mentions as read with additional analytics tracking
  Future<void> executeWithAnalytics(
    MarkMentionReadParams params, {
    required String source, // e.g., 'swipe', 'button', 'auto'
    required String context, // e.g., 'list_view', 'detail_view'
  }) async {
    try {
      await execute(params);

      // Here you would typically track the analytics event
      // Analytics.track('mention_marked_read', {
      //   'source': source,
      //   'context': context,
      //   'mention_count': _getMentionCount(params),
      //   'mark_all': params.markAll,
      // });
    } catch (e) {
      // Track failure analytics
      // Analytics.track('mention_mark_read_failed', {
      //   'source': source,
      //   'context': context,
      //   'error': e.toString(),
      // });
      rethrow;
    }
  }

  int _getMentionCount(MarkMentionReadParams params) {
    if (params.markAll) return -1; // Special value for "all"
    if (params.mentionIds != null) return params.mentionIds!.length;
    return 1;
  }
}
