import 'package:enterprise_communication_pro/enums/mention_enums.dart';
import 'package:enterprise_communication_pro/mentions/domain/entities/mention_user.dart'
    as user;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/mention.dart';
import '../../data/models/mention_model.dart' as model;

/// States for the MentionFeed Cubit
@immutable
abstract class MentionFeedState {
  const MentionFeedState();
}

/// Initial state when the cubit is first created
class MentionFeedInitial extends MentionFeedState {
  const MentionFeedInitial();
}

/// Loading state when fetching mentions
class MentionFeedLoading extends MentionFeedState {
  final bool isRefresh;
  const MentionFeedLoading({this.isRefresh = false});
}

/// Loaded state with mentions data
class MentionFeedLoaded extends MentionFeedState {
  final List<Mention> mentions;
  final int unreadCount;
  final bool hasReachedMax;
  final int currentPage;
  final bool isFiltered;

  const MentionFeedLoaded({
    required this.mentions,
    required this.unreadCount,
    this.hasReachedMax = false,
    this.currentPage = 1,
    this.isFiltered = false,
  });

  /// Helper method to check if the list is empty
  bool get isEmpty => mentions.isEmpty;

  /// Helper method to check if there are unread mentions
  bool get hasUnread => unreadCount > 0;

  /// Create a copy with updated values
  MentionFeedLoaded copyWith({
    List<Mention>? mentions,
    int? unreadCount,
    bool? hasReachedMax,
    int? currentPage,
    bool? isFiltered,
  }) {
    return MentionFeedLoaded(
      mentions: mentions ?? this.mentions,
      unreadCount: unreadCount ?? this.unreadCount,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      isFiltered: isFiltered ?? this.isFiltered,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionFeedLoaded &&
        listEquals(other.mentions, mentions) &&
        other.unreadCount == unreadCount &&
        other.hasReachedMax == hasReachedMax &&
        other.currentPage == currentPage &&
        other.isFiltered == isFiltered;
  }

  @override
  int get hashCode {
    return mentions.hashCode ^
        unreadCount.hashCode ^
        hasReachedMax.hashCode ^
        currentPage.hashCode ^
        isFiltered.hashCode;
  }

  @override
  String toString() {
    return 'MentionFeedLoaded(mentions: ${mentions.length}, unread: $unreadCount, page: $currentPage, hasMore: $hasReachedMax)';
  }
}

/// Error state when something goes wrong
class MentionFeedError extends MentionFeedState {
  final String message;
  final DateTime timestamp;
  final Object? originalError;

  MentionFeedError({required this.message, this.originalError})
    : timestamp = DateTime.now();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MentionFeedError &&
        other.message == message &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => message.hashCode ^ timestamp.hashCode;

  @override
  String toString() {
    return 'MentionFeedError(message: $message, timestamp: $timestamp)';
  }
}

/// Cubit for managing the mention feed state
class MentionFeedCubit extends Cubit<MentionFeedState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Pagination and filtering state
  static const int _pageSize = 20;
  int _currentPage = 1;
  bool _hasReachedMax = false;
  bool _isLoading = false;
  DocumentSnapshot? _lastDocument;
  // Filtering state
  bool _showUnreadOnly = false;
  MentionType? _currentTypeFilter;

  // SIMPLE CONSTRUCTOR - NO DEPENDENCIES
  MentionFeedCubit() : super(const MentionFeedInitial());

  /// Loads the initial mentions feed
  /// Loads the initial mentions feed
  Future<void> loadMentions() async {
    if (_isLoading) return;

    _isLoading = true;
    _currentPage = 1;
    _hasReachedMax = false;
    _lastDocument = null;
    emit(const MentionFeedLoading());

    try {
      // USE FIREBASE DIRECTLY
      Query query = _firestore
          .collection('mentions')
          .orderBy('timestamp', descending: true)
          .limit(_pageSize);

      if (_showUnreadOnly) {
        query = query.where('isRead', isEqualTo: false);
      }

      final snapshot = await query.get();

      // STORE LAST DOCUMENT FOR PAGINATION
      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;
      }

      final mentionModels = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        final safeData = Map<String, dynamic>.from(data ?? {});
        safeData['id'] = doc.id; // Ensure ID is included

        // FIX: Convert Firebase Timestamp to DateTime
        _convertTimestamps(safeData);

        return model.MentionModel.fromJson(safeData);
      }).toList();

      final mentions = mentionModels
          .map((model) => _convertToEntity(model))
          .toList();
      final unreadCount = mentions.where((mention) => !mention.isRead).length;

      _currentPage++;
      _isLoading = false;
      _hasReachedMax = snapshot.docs.length < _pageSize;

      emit(
        MentionFeedLoaded(
          mentions: mentions,
          unreadCount: unreadCount,
          currentPage: _currentPage,
          hasReachedMax: _hasReachedMax, // Use the stored value
          isFiltered: _showUnreadOnly || _currentTypeFilter != null,
        ),
      );
    } catch (e) {
      _isLoading = false;
      emit(
        MentionFeedError(
          message: 'Failed to load mentions: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  // ADD THIS HELPER METHOD to your MentionFeedCubit class
  void _convertTimestamps(Map<String, dynamic> data) {
    // Convert timestamp field
    if (data['timestamp'] != null) {
      if (data['timestamp'] is Timestamp) {
        data['timestamp'] = (data['timestamp'] as Timestamp).toDate();
      }
    }

    // Convert readAt field if it exists
    if (data['readAt'] != null) {
      if (data['readAt'] is Timestamp) {
        data['readAt'] = (data['readAt'] as Timestamp).toDate();
      }
    }

    // Convert any other timestamp fields you might have
    if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
      data['createdAt'] = (data['createdAt'] as Timestamp).toDate();
    }

    if (data['updatedAt'] != null && data['updatedAt'] is Timestamp) {
      data['updatedAt'] = (data['updatedAt'] as Timestamp).toDate();
    }
  }

  Future<void> loadMoreMentions() async {
    if (_isLoading || _hasReachedMax || state is! MentionFeedLoaded) return;

    _isLoading = true;
    final currentState = state as MentionFeedLoaded;

    try {
      // USE FIREBASE DIRECTLY
      Query query = _firestore
          .collection('mentions')
          .orderBy('timestamp', descending: true)
          .limit(_pageSize);

      // USE STORED LAST DOCUMENT INSTEAD OF _getLastDocument
      if (_lastDocument != null) {
        query = query.startAfterDocument(_lastDocument!);
      }

      if (_showUnreadOnly) {
        query = query.where('isRead', isEqualTo: false);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        _hasReachedMax = true;
        _isLoading = false;
        emit(currentState.copyWith(hasReachedMax: true));
        return;
      }

      // UPDATE LAST DOCUMENT FOR NEXT PAGINATION
      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;
      }

      final newMentionModels = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        final safeData = Map<String, dynamic>.from(data ?? {});
        safeData['id'] = doc.id;

        // FIX: Convert Firebase Timestamp to DateTime
        _convertTimestamps(safeData);

        return model.MentionModel.fromJson(safeData);
      }).toList();

      final newMentions = newMentionModels
          .map((model) => _convertToEntity(model))
          .toList();
      final allMentions = [...currentState.mentions, ...newMentions];
      final unreadCount = allMentions
          .where((mention) => !mention.isRead)
          .length;

      _currentPage++;
      _isLoading = false;
      _hasReachedMax = snapshot.docs.length < _pageSize;

      emit(
        MentionFeedLoaded(
          mentions: allMentions,
          unreadCount: unreadCount,
          currentPage: _currentPage,
          hasReachedMax: _hasReachedMax, // Use the stored value
          isFiltered: _showUnreadOnly || _currentTypeFilter != null,
        ),
      );
    } catch (e) {
      _isLoading = false;
      emit(
        MentionFeedError(
          message: 'Failed to load more mentions: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Refreshes the mentions feed
  Future<void> refreshMentions() async {
    if (_isLoading) return;

    _isLoading = true;
    final currentState = state;

    // Show refresh indicator while keeping current data
    if (currentState is MentionFeedLoaded) {
      emit(currentState.copyWith());
    } else {
      emit(const MentionFeedLoading(isRefresh: true));
    }

    try {
      // USE FIREBASE DIRECTLY - reload all data
      Query query = _firestore
          .collection('mentions')
          .orderBy('timestamp', descending: true)
          .limit(_pageSize * _currentPage);

      if (_showUnreadOnly) {
        query = query.where('isRead', isEqualTo: false);
      }

      final snapshot = await query.get();

      final mentionModels = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        final safeData = Map<String, dynamic>.from(data ?? {});
        safeData['id'] = doc.id;
        return model.MentionModel.fromJson(safeData);
      }).toList();

      final mentions = mentionModels
          .map((model) => _convertToEntity(model))
          .toList();
      final unreadCount = mentions.where((mention) => !mention.isRead).length;

      _isLoading = false;

      emit(
        MentionFeedLoaded(
          mentions: mentions,
          unreadCount: unreadCount,
          currentPage: _currentPage,
          hasReachedMax: mentionModels.length < _pageSize * _currentPage,
          isFiltered: _showUnreadOnly || _currentTypeFilter != null,
        ),
      );
    } catch (e) {
      _isLoading = false;
      // Revert to previous state on error
      if (currentState is MentionFeedLoaded) {
        emit(currentState);
      } else {
        emit(
          MentionFeedError(
            message: 'Failed to refresh mentions: ${e.toString()}',
            originalError: e,
          ),
        );
      }
    }
  }

  /// Marks a mention as read
  Future<void> markAsRead(String mentionId) async {
    if (state is! MentionFeedLoaded) return;

    final currentState = state as MentionFeedLoaded;

    try {
      // USE FIREBASE DIRECTLY
      await _firestore.collection('mentions').doc(mentionId).update({
        'isRead': true,
      });

      // Update local state
      final updatedMentions = currentState.mentions.map((mention) {
        if (mention.id == mentionId) {
          return mention.markAsRead();
        }
        return mention;
      }).toList();

      final unreadCount = updatedMentions
          .where((mention) => !mention.isRead)
          .length;

      emit(
        currentState.copyWith(
          mentions: updatedMentions,
          unreadCount: unreadCount,
        ),
      );
    } catch (e) {
      // Don't change state on error, just show notification if needed
      print('Failed to mark mention as read: $e');
    }
  }

  /// Marks all mentions as read
  Future<void> markAllAsRead() async {
    if (state is! MentionFeedLoaded) return;

    final currentState = state as MentionFeedLoaded;

    try {
      // USE FIREBASE DIRECTLY - update all mentions for current user
      final batch = _firestore.batch();

      for (final mention in currentState.mentions.where((m) => !m.isRead)) {
        final docRef = _firestore.collection('mentions').doc(mention.id);
        batch.update(docRef, {'isRead': true});
      }

      await batch.commit();

      // Update all mentions to read locally
      final updatedMentions = currentState.mentions
          .map((mention) => mention.markAsRead())
          .toList();

      emit(currentState.copyWith(mentions: updatedMentions, unreadCount: 0));
    } catch (e) {
      print('Failed to mark all mentions as read: $e');
    }
  }

  /// Filters mentions to show only unread
  Future<void> showUnreadOnly(bool showUnread) async {
    _showUnreadOnly = showUnread;
    await loadMentions();
  }

  /// Filters mentions by type
  Future<void> filterByType(MentionType? type) async {
    _currentTypeFilter = type;
    await loadMentions();
  }

  /// Searches mentions by query
  Future<void> searchMentions(String query) async {
    if (state is! MentionFeedLoaded) {
      await loadMentions();
      return;
    }

    final currentState = state as MentionFeedLoaded;

    if (query.isEmpty) {
      // Clear search - reload original data
      await loadMentions();
    } else {
      // Filter existing data locally for instant results
      final filteredMentions = currentState.mentions.where((mention) {
        return mention.sender.name.toLowerCase().contains(
              query.toLowerCase(),
            ) ||
            mention.messagePreview.toLowerCase().contains(
              query.toLowerCase(),
            ) ||
            mention.channelName.toLowerCase().contains(query.toLowerCase());
      }).toList();

      emit(currentState.copyWith(mentions: filteredMentions, isFiltered: true));
    }
  }

  /// Deletes a mention
  // In MentionFeedCubit
  Future<void> deleteMention(String mentionId) async {
    try {
      // Update UI immediately
      final state = this.state;
      if (state is MentionFeedLoaded) {
        final updatedMentions = state.mentions
            .where((m) => m.id != mentionId)
            .toList();
        emit(state.copyWith(mentions: updatedMentions));
      }

      // Delete from Firestore
      await FirebaseFirestore.instance
          .collection('mentions')
          .doc(mentionId)
          .delete();
    } catch (e) {
      // Reload if delete fails
      await loadMentions();
      throw e; // Re-throw to handle in UI
    }
  }

  /// Toggles the read status of a mention
  Future<void> toggleReadStatus(String mentionId) async {
    if (state is! MentionFeedLoaded) return;

    final currentState = state as MentionFeedLoaded;
    final mention = currentState.mentions.firstWhere(
      (m) => m.id == mentionId,
      orElse: () => Mention.empty(),
    );

    if (mention.isEmpty) return;

    if (mention.isRead) {
      // Currently read - in most systems we can't mark as unread via API
      // So we'll just reload to get the actual state
      await refreshMentions();
    } else {
      await markAsRead(mentionId);
    }
  }

  /// Clears all filters and shows all mentions
  Future<void> clearFilters() async {
    _showUnreadOnly = false;
    _currentTypeFilter = null;
    await loadMentions();
  }

  /// Gets the current unread count
  int get currentUnreadCount {
    if (state is MentionFeedLoaded) {
      return (state as MentionFeedLoaded).unreadCount;
    }
    return 0;
  }

  /// Checks if we're currently loading
  bool get isLoading => _isLoading;

  /// Checks if we can load more
  bool get canLoadMore {
    return state is MentionFeedLoaded && !_isLoading && !_hasReachedMax;
  }

  // Private helper method to get last document for pagination

  // Private helper method to convert model to entity
  Mention _convertToEntity(model.MentionModel model) {
    return Mention(
      id: model.id,
      messageId: model.messageId,
      channelId: model.channelId,
      channelName: model.channelName,
      sender: user.MentionUser(
        id: model.sender.id,
        name: model.sender.name,
        email: model.sender.email,
        avatarUrl: model.sender.avatarUrl,
        jobTitle: model.sender.jobTitle,
        department: model.sender.department,
        isActive: model.sender.isActive,
        lastActive: model.sender.lastActive,
        presence: model.sender.presence,
        roles: model.sender.roles,
        phoneNumber: model.sender.phoneNumber,
        createdAt: model.sender.createdAt,
        updatedAt: model.sender.updatedAt,
        isAvailable: null,
      ),
      mentionedUsers: model.mentionedUsers
          .map(
            (userModel) => user.MentionUser(
              id: userModel.id,
              name: userModel.name,
              email: userModel.email,
              avatarUrl: userModel.avatarUrl,
              jobTitle: userModel.jobTitle,
              department: userModel.department,
              isActive: userModel.isActive,
              lastActive: userModel.lastActive,
              presence: userModel.presence,
              roles: userModel.roles,
              phoneNumber: userModel.phoneNumber,
              createdAt: userModel.createdAt,
              updatedAt: userModel.updatedAt,
              isAvailable: null,
            ),
          )
          .toList(),
      messagePreview: model.messagePreview,
      fullMessage: model.fullMessage,
      type: model.type,
      context: model.context,
      isRead: model.isRead,
      isUrgent: model.isUrgent,
      timestamp: model.timestamp,
      readAt: model.readAt,
      metadata: model.metadata,
      availableActions: model.availableActions,
      status: model.status,
    );
  }

  /// Retry loading after an error
  Future<void> retry() async {
    if (state is MentionFeedError) {
      await loadMentions();
    }
  }

  @override
  Future<void> close() {
    _isLoading = false;
    return super.close();
  }
}

/// Extension for additional utility methods
extension MentionFeedCubitExtensions on MentionFeedCubit {
  /// Gets mentions that require immediate attention
  List<Mention> get urgentMentions {
    if (state is! MentionFeedLoaded) return [];

    final currentState = state as MentionFeedLoaded;
    return currentState.mentions
        .where((mention) => mention.requiresImmediateAttention)
        .toList();
  }

  /// Gets mentions by a specific sender
  List<Mention> getMentionsBySender(String senderId) {
    if (state is! MentionFeedLoaded) return [];

    final currentState = state as MentionFeedLoaded;
    return currentState.mentions
        .where((mention) => mention.sender.id == senderId)
        .toList();
  }

  /// Checks if a specific mention exists
  bool containsMention(String mentionId) {
    if (state is! MentionFeedLoaded) return false;

    final currentState = state as MentionFeedLoaded;
    return currentState.mentions.any((mention) => mention.id == mentionId);
  }
}
