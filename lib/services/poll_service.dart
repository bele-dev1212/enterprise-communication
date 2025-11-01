import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/poll_model.dart';

class PollService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Enhanced getPolls with filtering and sorting
  Stream<List<Poll>> getPolls({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
    PollFilters filters = const PollFilters(),
    PollSort sort = PollSort.newestFirst,
  }) {
    return _firestore
        .collection('polls')
        .orderBy(_getSortField(sort), descending: _isDescending(sort))
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Poll.fromMap(doc.data()))
              .where(
                (poll) =>
                    _shouldShowPoll(poll, userId, userDepartments, userTeams),
              )
              .where((poll) => filters.shouldShowPoll(poll, userId))
              .toList();
        });
  }

  // Get single poll by ID
  Stream<Poll?> getPollById(String pollId) {
    return _firestore.collection('polls').doc(pollId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists) {
        return Poll.fromMap(snapshot.data()!);
      }
      return null;
    });
  }

  // Get user's created polls
  Stream<List<Poll>> getUserPolls(String userId) {
    return _firestore
        .collection('polls')
        .where('authorId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Poll.fromMap(doc.data())).toList();
        });
  }

  // Get polls where user hasn't voted
  Stream<List<Poll>> getUnvotedPolls({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return getPolls(
      userId: userId,
      userDepartments: userDepartments,
      userTeams: userTeams,
    ).map((polls) {
      return polls
          .where((poll) => !poll.hasUserVoted(userId) && poll.isActive)
          .toList();
    });
  }

  // Get active polls (not expired or closed)
  Stream<List<Poll>> getActivePolls({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return getPolls(
      userId: userId,
      userDepartments: userDepartments,
      userTeams: userTeams,
    ).map((polls) {
      return polls.where((poll) => poll.isActive).toList();
    });
  }

  // Get expired polls
  Stream<List<Poll>> getExpiredPolls({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return getPolls(
      userId: userId,
      userDepartments: userDepartments,
      userTeams: userTeams,
    ).map((polls) {
      return polls.where((poll) => poll.isExpired || poll.isClosed).toList();
    });
  }

  // Get urgent polls (ending soon)
  Stream<List<Poll>> getUrgentPolls({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return getPolls(
      userId: userId,
      userDepartments: userDepartments,
      userTeams: userTeams,
    ).map((polls) {
      return polls.where((poll) => poll.isUrgent && poll.isActive).toList();
    });
  }

  bool _shouldShowPoll(
    Poll poll,
    String userId,
    List<String> userDepartments,
    List<String> userTeams,
  ) {
    // Show if no specific targets
    if (poll.targetDepartments.isEmpty && poll.targetTeams.isEmpty) {
      return true;
    }

    // Show if user's department is targeted
    if (poll.targetDepartments.isNotEmpty &&
        userDepartments.any((dept) => poll.targetDepartments.contains(dept))) {
      return true;
    }

    // Show if user's team is targeted
    if (poll.targetTeams.isNotEmpty &&
        userTeams.any((team) => poll.targetTeams.contains(team))) {
      return true;
    }

    return false;
  }

  // Enhanced create poll with validation
  Future<void> createPoll(Poll poll) async {
    // Validate poll data
    if (poll.question.isEmpty) {
      throw Exception('Poll question cannot be empty');
    }
    if (poll.options.length < 2) {
      throw Exception('Poll must have at least 2 options');
    }
    if (poll.expiresAt.isBefore(DateTime.now())) {
      throw Exception('Poll expiration date must be in the future');
    }

    await _firestore.collection('polls').doc(poll.id).set(poll.toMap());
  }

  // Update poll
  Future<void> updatePoll(Poll poll) async {
    final updatedPoll = poll.copyWith();

    await _firestore
        .collection('polls')
        .doc(poll.id)
        .update(updatedPoll.toMap());
  }

  // Enhanced vote in poll with better validation
  Future<void> voteInPoll({
    required String pollId,
    required List<String> optionIds,
    required String userId,
  }) async {
    final pollDoc = await _firestore.collection('polls').doc(pollId).get();

    if (!pollDoc.exists) {
      throw Exception('Poll not found');
    }

    final poll = Poll.fromMap(pollDoc.data()!);

    // Validate voting
    if (poll.hasUserVoted(userId) && !poll.allowMultipleSelections) {
      throw Exception('You have already voted in this poll');
    }

    if (poll.isExpired || poll.isClosed) {
      throw Exception('This poll is closed');
    }

    if (optionIds.isEmpty) {
      throw Exception('Please select at least one option');
    }

    if (!poll.allowMultipleSelections && optionIds.length > 1) {
      throw Exception('This poll allows only single selection');
    }

    // Validate that option IDs exist
    final validOptionIds = poll.options.map((option) => option.id).toList();
    for (final optionId in optionIds) {
      if (!validOptionIds.contains(optionId)) {
        throw Exception('Invalid option selected');
      }
    }

    final updatedOptions = poll.options.map((option) {
      if (optionIds.contains(option.id)) {
        final updatedVotedBy = option.votedBy.toList();
        if (!updatedVotedBy.contains(userId)) {
          updatedVotedBy.add(userId);
        }
        return option.copyWith(
          votes: option.votes + 1,
          votedBy: updatedVotedBy,
        );
      }
      return option;
    }).toList();

    await _firestore.collection('polls').doc(pollId).update({
      'options': updatedOptions.map((o) => o.toMap()).toList(),
      'votedBy': FieldValue.arrayUnion([userId]),
    });
  }

  // Remove vote from poll
  Future<void> removeVote({
    required String pollId,
    required String userId,
  }) async {
    final pollDoc = await _firestore.collection('polls').doc(pollId).get();

    if (pollDoc.exists) {
      final poll = Poll.fromMap(pollDoc.data()!);

      if (!poll.hasUserVoted(userId)) {
        throw Exception('You have not voted in this poll');
      }

      final updatedOptions = poll.options.map((option) {
        if (option.votedBy.contains(userId)) {
          final updatedVotedBy = option.votedBy
              .where((id) => id != userId)
              .toList();
          return option.copyWith(
            votes: option.votes - 1,
            votedBy: updatedVotedBy,
          );
        }
        return option;
      }).toList();

      await _firestore.collection('polls').doc(pollId).update({
        'options': updatedOptions.map((o) => o.toMap()).toList(),
        'votedBy': FieldValue.arrayRemove([userId]),
      });
    }
  }

  // Add comment to poll
  Future<void> addComment({
    required String pollId,
    required PollComment comment,
  }) async {
    await _firestore.collection('polls').doc(pollId).update({
      'comments': FieldValue.arrayUnion([comment.toMap()]),
    });
  }

  // Add reply to a poll comment
  Future<void> addReplyToComment({
    required String pollId,
    required String commentId,
    required PollComment reply,
  }) async {
    final pollDoc = await _firestore.collection('polls').doc(pollId).get();

    if (pollDoc.exists) {
      final poll = Poll.fromMap(pollDoc.data()!);
      final updatedComments = poll.comments.map((comment) {
        if (comment.id == commentId) {
          return comment.addReply(reply);
        }
        return comment;
      }).toList();

      await _firestore.collection('polls').doc(pollId).update({
        'comments': updatedComments.map((c) => c.toMap()).toList(),
      });
    }
  }

  // Like/unlike a poll comment
  Future<void> likeComment({
    required String pollId,
    required String commentId,
    required String userId,
  }) async {
    final pollDoc = await _firestore.collection('polls').doc(pollId).get();

    if (pollDoc.exists) {
      final poll = Poll.fromMap(pollDoc.data()!);
      final updatedComments = poll.comments.map((comment) {
        if (comment.id == commentId) {
          return comment.toggleLike(userId);
        }
        return comment;
      }).toList();

      await _firestore.collection('polls').doc(pollId).update({
        'comments': updatedComments.map((c) => c.toMap()).toList(),
      });
    }
  }

  // Close poll
  Future<void> closePoll(String pollId) async {
    await _firestore.collection('polls').doc(pollId).update({'isClosed': true});
  }

  // Reopen poll
  Future<void> reopenPoll(String pollId) async {
    await _firestore.collection('polls').doc(pollId).update({
      'isClosed': false,
    });
  }

  // Pin/unpin poll
  Future<void> pinPoll(String pollId, bool pin) async {
    await _firestore.collection('polls').doc(pollId).update({'isPinned': pin});
  }

  // Extend poll expiration
  Future<void> extendPollExpiration(
    String pollId,
    DateTime newExpiresAt,
  ) async {
    if (newExpiresAt.isBefore(DateTime.now())) {
      throw Exception('New expiration date must be in the future');
    }

    await _firestore.collection('polls').doc(pollId).update({
      'expiresAt': newExpiresAt.millisecondsSinceEpoch,
    });
  }

  // Update poll priority
  Future<void> updatePollPriority(String pollId, int priority) async {
    if (priority < 1 || priority > 5) {
      throw Exception('Priority must be between 1 and 5');
    }

    await _firestore.collection('polls').doc(pollId).update({
      'priority': priority,
    });
  }

  // Delete poll
  Future<void> deletePoll(String pollId) async {
    await _firestore.collection('polls').doc(pollId).delete();
  }

  // Delete multiple polls
  Future<void> deleteMultiplePolls(List<String> pollIds) async {
    final batch = _firestore.batch();

    for (final pollId in pollIds) {
      final docRef = _firestore.collection('polls').doc(pollId);
      batch.delete(docRef);
    }

    await batch.commit();
  }

  // Search polls
  Stream<List<Poll>> searchPolls({
    required String query,
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return _firestore
        .collection('polls')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Poll.fromMap(doc.data()))
              .where(
                (poll) =>
                    _shouldShowPoll(poll, userId, userDepartments, userTeams),
              )
              .where(
                (poll) =>
                    poll.question.toLowerCase().contains(query.toLowerCase()) ||
                    poll.description.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    poll.authorName.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    poll.options.any(
                      (option) => option.text.toLowerCase().contains(
                        query.toLowerCase(),
                      ),
                    ),
              )
              .toList();
        });
  }

  // Get poll statistics
  Future<PollStats> getPollStats(String authorId) async {
    final snapshot = await _firestore
        .collection('polls')
        .where('authorId', isEqualTo: authorId)
        .get();

    final polls = snapshot.docs
        .map((doc) => Poll.fromMap(doc.data()!))
        .toList();

    final totalPolls = polls.length;
    final activePolls = polls.where((poll) => poll.isActive).length;
    final closedPolls = polls.where((poll) => poll.isClosed).length;
    final expiredPolls = polls.where((poll) => poll.isExpired).length;
    final totalVotes = polls.fold(0, (sum, poll) => sum + poll.totalVotes);
    final totalComments = polls.fold(
      0,
      (sum, poll) => sum + poll.comments.length,
    );
    final mostVotedPoll = polls.isNotEmpty
        ? polls.reduce((a, b) => a.totalVotes > b.totalVotes ? a : b)
        : null;

    return PollStats(
      totalPolls: totalPolls,
      activePolls: activePolls,
      closedPolls: closedPolls,
      expiredPolls: expiredPolls,
      totalVotes: totalVotes,
      totalComments: totalComments,
      mostVotedPoll: mostVotedPoll,
    );
  }

  // Get user voting statistics
  Future<UserVotingStats> getUserVotingStats(String userId) async {
    final snapshot = await _firestore.collection('polls').get();

    final allPolls = snapshot.docs
        .map((doc) => Poll.fromMap(doc.data()!))
        .toList();

    final votedPolls = allPolls
        .where((poll) => poll.hasUserVoted(userId))
        .length;
    final availablePolls = allPolls
        .where((poll) => poll.isActive && !poll.hasUserVoted(userId))
        .length;
    final closedPolls = allPolls
        .where(
          (poll) =>
              (poll.isExpired || poll.isClosed) && poll.hasUserVoted(userId),
        )
        .length;

    return UserVotingStats(
      totalVoted: votedPolls,
      availableToVote: availablePolls,
      closedVoted: closedPolls,
      participationRate: allPolls.isNotEmpty
          ? (votedPolls / allPolls.length) * 100
          : 0,
    );
  }

  // Helper methods for sorting
  String _getSortField(PollSort sort) {
    switch (sort) {
      case PollSort.newestFirst:
      case PollSort.oldestFirst:
        return 'createdAt';
      case PollSort.mostVoted:
        return 'totalVotes';
      case PollSort.endingSoon:
        return 'expiresAt';
      case PollSort.mostCommented:
        return 'comments';
      case PollSort.highestPriority:
        return 'priority';
    }
  }

  bool _isDescending(PollSort sort) {
    switch (sort) {
      case PollSort.newestFirst:
      case PollSort.mostVoted:
      case PollSort.mostCommented:
      case PollSort.highestPriority:
        return true;
      case PollSort.oldestFirst:
      case PollSort.endingSoon:
        return false;
    }
  }
}

// Enhanced sorting options
enum PollSort {
  newestFirst,
  oldestFirst,
  mostVoted,
  endingSoon,
  mostCommented,
  highestPriority,
}

// Statistics classes
class PollStats {
  final int totalPolls;
  final int activePolls;
  final int closedPolls;
  final int expiredPolls;
  final int totalVotes;
  final int totalComments;
  final Poll? mostVotedPoll;

  const PollStats({
    required this.totalPolls,
    required this.activePolls,
    required this.closedPolls,
    required this.expiredPolls,
    required this.totalVotes,
    required this.totalComments,
    this.mostVotedPoll,
  });
}

class UserVotingStats {
  final int totalVoted;
  final int availableToVote;
  final int closedVoted;
  final double participationRate;

  const UserVotingStats({
    required this.totalVoted,
    required this.availableToVote,
    required this.closedVoted,
    required this.participationRate,
  });
}
