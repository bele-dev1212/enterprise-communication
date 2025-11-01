import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/announcement_model.dart';

class AnnouncementService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Enhanced getAnnouncements with filtering and sorting
  // Enhanced getAnnouncements with proper Firestore querying
  // Enhanced getAnnouncements with proper Firestore querying
  Stream<List<Announcement>> getAnnouncements({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
    AnnouncementFilters filters = const AnnouncementFilters(),
    AnnouncementSort sort = AnnouncementSort.newestFirst,
  }) {
    print('🔍 ANNOUNCEMENT SERVICE - LOADING ANNOUNCEMENTS');
    print('👤 User ID: $userId');
    print('🏢 User Departments: $userDepartments');
    print('👥 User Teams: $userTeams');

    // Create base query
    Query query = _firestore.collection('announcements');

    // Apply sorting
    query = query.orderBy(_getSortField(sort), descending: _isDescending(sort));

    return query.snapshots().map((snapshot) {
      print('📊 FIRESTORE RESPONSE: ${snapshot.docs.length} documents found');

      final announcements = snapshot.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            print('📄 Document ID: ${doc.id}');
            print('📝 Document Data: $data');

            // ✅ FIX: Always use document ID as the announcement ID
            final announcementData = {...data, 'id': doc.id};

            final announcement = Announcement.fromMap(announcementData);
            print('✅ Created Announcement: ${announcement.title}');
            return announcement;
          })
          .where(
            (announcement) => _shouldShowAnnouncement(
              announcement,
              userId,
              userDepartments,
              userTeams,
            ),
          )
          .toList();

      print('🎯 FILTERED ANNOUNCEMENTS: ${announcements.length}');
      return announcements;
    });
  }

  // Get single announcement by ID
  // Get single announcement by ID
  Stream<Announcement?> getAnnouncementById(String announcementId) {
    return _firestore
        .collection('announcements')
        .doc(announcementId)
        .snapshots()
        .map((snapshot) {
          if (snapshot.exists) {
            // ✅ FIX: Include document ID
            return Announcement.fromMap({
              ...snapshot.data()!,
              'id': snapshot.id,
            });
          }
          return null;
        });
  }

  // Get user's announcements (created by user)
  // Get user's announcements (created by user)
  Stream<List<Announcement>> getUserAnnouncements(String userId) {
    return _firestore
        .collection('announcements')
        .where('authorId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Announcement.fromMap({...doc.data(), 'id': doc.id}))
              .toList();
        });
  }

  // Get unread announcements count
  Stream<int> getUnreadCount({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return getAnnouncements(
      userId: userId,
      userDepartments: userDepartments,
      userTeams: userTeams,
    ).map((announcements) {
      return announcements
          .where((announcement) => !announcement.hasUserRead(userId))
          .length;
    });
  }

  // Get urgent announcements
  Stream<List<Announcement>> getUrgentAnnouncements({
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return getAnnouncements(
      userId: userId,
      userDepartments: userDepartments,
      userTeams: userTeams,
    ).map((announcements) {
      return announcements
          .where(
            (announcement) => announcement.isUrgent && !announcement.isExpired,
          )
          .toList();
    });
  }

  bool _shouldShowAnnouncement(
    Announcement announcement,
    String userId,
    List<String> userDepartments,
    List<String> userTeams,
  ) {
    // Show if no specific targets (company-wide)
    if (announcement.targetDepartments.isEmpty &&
        announcement.targetTeams.isEmpty) {
      return true;
    }

    // Show if user's department is targeted
    if (announcement.targetDepartments.isNotEmpty) {
      final hasMatchingDepartment = userDepartments.any(
        (userDept) => announcement.targetDepartments.contains(userDept),
      );
      if (hasMatchingDepartment) return true;
    }

    // Show if user's team is targeted
    if (announcement.targetTeams.isNotEmpty) {
      final hasMatchingTeam = userTeams.any(
        (userTeam) => announcement.targetTeams.contains(userTeam),
      );
      if (hasMatchingTeam) return true;
    }

    return false;
  }

  // Enhanced create announcement with validation
  Future<void> createAnnouncement(Announcement announcement) async {
    // Validate announcement data
    if (announcement.title.isEmpty) {
      throw Exception('Announcement title cannot be empty');
    }
    if (announcement.content.isEmpty) {
      throw Exception('Announcement content cannot be empty');
    }

    await _firestore
        .collection('announcements')
        .doc(announcement.id)
        .set(announcement.toMap());
  }

  // Update announcement
  Future<void> updateAnnouncement(Announcement announcement) async {
    final updatedAnnouncement = announcement.copyWith(
      updatedAt: DateTime.now(),
    );

    await _firestore
        .collection('announcements')
        .doc(announcement.id)
        .update(updatedAnnouncement.toMap());
  }

  // Mark announcement as read
  Future<void> markAsRead(String announcementId, String userId) async {
    await _firestore.collection('announcements').doc(announcementId).update({
      'readBy': FieldValue.arrayUnion([userId]),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Mark multiple announcements as read
  Future<void> markMultipleAsRead(
    List<String> announcementIds,
    String userId,
  ) async {
    final batch = _firestore.batch();

    for (final announcementId in announcementIds) {
      final docRef = _firestore.collection('announcements').doc(announcementId);
      batch.update(docRef, {
        'readBy': FieldValue.arrayUnion([userId]),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    }

    await batch.commit();
  }

  // Add comment to announcement
  Future<void> addComment({
    required String announcementId,
    required Comment comment,
  }) async {
    await _firestore.collection('announcements').doc(announcementId).update({
      'comments': FieldValue.arrayUnion([comment.toMap()]),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Add reply to a comment
  Future<void> addReply({
    required String announcementId,
    required String commentId,
    required Comment reply,
  }) async {
    final announcementDoc = await _firestore
        .collection('announcements')
        .doc(announcementId)
        .get();

    if (announcementDoc.exists) {
      final announcement = Announcement.fromMap(announcementDoc.data()!);
      final updatedComments = announcement.comments.map((comment) {
        if (comment.id == commentId) {
          return comment.addReply(reply);
        }
        return comment;
      }).toList();

      await _firestore.collection('announcements').doc(announcementId).update({
        'comments': updatedComments.map((c) => c.toMap()).toList(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  // Like/unlike a comment
  Future<void> likeComment({
    required String announcementId,
    required String commentId,
    required String userId,
  }) async {
    final announcementDoc = await _firestore
        .collection('announcements')
        .doc(announcementId)
        .get();

    if (announcementDoc.exists) {
      final announcement = Announcement.fromMap(announcementDoc.data()!);
      final updatedComments = announcement.comments.map((comment) {
        if (comment.id == commentId) {
          return comment.toggleLike(userId);
        }
        return comment;
      }).toList();

      await _firestore.collection('announcements').doc(announcementId).update({
        'comments': updatedComments.map((c) => c.toMap()).toList(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  // Pin/unpin announcement
  Future<void> pinAnnouncement(String announcementId, bool pin) async {
    await _firestore.collection('announcements').doc(announcementId).update({
      'isPinned': pin,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Toggle announcement importance
  Future<void> toggleImportance(String announcementId, bool isImportant) async {
    await _firestore.collection('announcements').doc(announcementId).update({
      'isImportant': isImportant,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Update announcement priority
  Future<void> updatePriority(String announcementId, int priority) async {
    if (priority < 1 || priority > 5) {
      throw Exception('Priority must be between 1 and 5');
    }

    await _firestore.collection('announcements').doc(announcementId).update({
      'priority': priority,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Delete announcement
  Future<void> deleteAnnouncement(String announcementId) async {
    await _firestore.collection('announcements').doc(announcementId).delete();
  }

  // Delete multiple announcements
  Future<void> deleteMultipleAnnouncements(List<String> announcementIds) async {
    final batch = _firestore.batch();

    for (final announcementId in announcementIds) {
      final docRef = _firestore.collection('announcements').doc(announcementId);
      batch.delete(docRef);
    }

    await batch.commit();
  }

  // Search announcements
  Stream<List<Announcement>> searchAnnouncements({
    required String query,
    required String userId,
    required List<String> userDepartments,
    required List<String> userTeams,
  }) {
    return _firestore
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Announcement.fromMap(doc.data()))
              .where(
                (announcement) => _shouldShowAnnouncement(
                  announcement,
                  userId,
                  userDepartments,
                  userTeams,
                ),
              )
              .where(
                (announcement) =>
                    announcement.title.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    announcement.content.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    announcement.authorName.toLowerCase().contains(
                      query.toLowerCase(),
                    ),
              )
              .toList();
        });
  }

  // Get announcement statistics
  Future<AnnouncementStats> getAnnouncementStats(String authorId) async {
    final snapshot = await _firestore
        .collection('announcements')
        .where('authorId', isEqualTo: authorId)
        .get();

    final announcements = snapshot.docs
        .map((doc) => Announcement.fromMap(doc.data()))
        .toList();

    final totalAnnouncements = announcements.length;
    final totalViews = announcements.fold(
      0,
      (sum, announcement) => sum + announcement.readBy.length,
    );
    final totalComments = announcements.fold(
      0,
      (sum, announcement) => sum + announcement.comments.length,
    );
    final pinnedCount = announcements.where((a) => a.isPinned).length;
    final urgentCount = announcements.where((a) => a.isUrgent).length;

    return AnnouncementStats(
      totalAnnouncements: totalAnnouncements,
      totalViews: totalViews,
      totalComments: totalComments,
      pinnedCount: pinnedCount,
      urgentCount: urgentCount,
    );
  }

  // Helper methods for sorting
  String _getSortField(AnnouncementSort sort) {
    switch (sort) {
      case AnnouncementSort.newestFirst:
      case AnnouncementSort.oldestFirst:
        return 'createdAt';
      case AnnouncementSort.mostViewed:
        return 'readBy';
      case AnnouncementSort.mostCommented:
        return 'comments';
      case AnnouncementSort.highestPriority:
        return 'priority';
    }
  }

  bool _isDescending(AnnouncementSort sort) {
    switch (sort) {
      case AnnouncementSort.newestFirst:
      case AnnouncementSort.mostViewed:
      case AnnouncementSort.mostCommented:
      case AnnouncementSort.highestPriority:
        return true;
      case AnnouncementSort.oldestFirst:
        return false;
    }
  }
}

// Enhanced sorting options
enum AnnouncementSort {
  newestFirst,
  oldestFirst,
  mostViewed,
  mostCommented,
  highestPriority,
}

// Statistics class
class AnnouncementStats {
  final int totalAnnouncements;
  final int totalViews;
  final int totalComments;
  final int pinnedCount;
  final int urgentCount;

  const AnnouncementStats({
    required this.totalAnnouncements,
    required this.totalViews,
    required this.totalComments,
    required this.pinnedCount,
    required this.urgentCount,
  });
}
