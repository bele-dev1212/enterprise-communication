import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:enterprise_communication_pro/mentions/presentation/pages/mention_feed_page.dart';
import 'package:enterprise_communication_pro/screens/create_announcement_screen.dart';
import 'package:enterprise_communication_pro/screens/create_poll_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/announcement_model.dart';
import '../models/poll_model.dart';
import '../models/user_model.dart';
import '../services/announcement_service.dart';
import '../services/poll_service.dart';
import '../services/chat_service.dart';

class ActivityFeedScreen extends StatefulWidget {
  final UserModel currentUser;
  final SharedPreferences prefs;
  final VoidCallback onLogout;
  const ActivityFeedScreen({
    super.key,
    required this.prefs,
    required this.onLogout,
    required this.currentUser,
  });

  @override
  State<ActivityFeedScreen> createState() => _ActivityFeedScreenState();
}

class _ActivityFeedScreenState extends State<ActivityFeedScreen>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  @override
  bool get wantKeepAlive => true;

  final AnnouncementService _announcementService = AnnouncementService();
  final PollService _pollService = PollService();
  final ChatService _chatService = ChatService();
  List<Announcement> _announcements = [];
  bool _isLoading = true;
  List<Poll> _polls = [];
  Set<String> _expandedAnnouncements = {};
  Map<String, List<String>> _selectedPollOptions = {};
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // CHANGED: Length from 2 to 3 for the new Mentions tab
    _tabController = TabController(length: 3, vsync: this);
    _loadInitialData();
    _debugAnnouncements();
  }

  Future<void> _loadPolls() async {
    try {
      final polls = await _pollService
          .getPolls(
            userId: widget.currentUser.id,
            userDepartments: widget.currentUser.department.split(','),
            userTeams: widget.currentUser.teams,
          )
          .first;

      if (mounted) {
        setState(() {
          _polls = polls;
        });
      }
    } catch (e) {
      print('Error loading polls: $e');
      if (mounted) {
        setState(() {
          _polls = [];
        });
      }
    }
  }

  Future<void> _loadInitialData() async {
    try {
      await Future.wait([_loadPolls()]);
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading activity feed: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _toggleAnnouncementExpansion(String announcementId) {
    setState(() {
      if (_expandedAnnouncements.contains(announcementId)) {
        _expandedAnnouncements.remove(announcementId);
      } else {
        _expandedAnnouncements.add(announcementId);
      }
    });
  }

  void _togglePollOption(String pollId, String optionId, bool isMultiSelect) {
    setState(() {
      if (!_selectedPollOptions.containsKey(pollId)) {
        _selectedPollOptions[pollId] = [];
      }

      final selectedOptions = _selectedPollOptions[pollId]!;

      if (selectedOptions.contains(optionId)) {
        selectedOptions.remove(optionId);
      } else {
        if (!isMultiSelect) {
          selectedOptions.clear();
        }
        selectedOptions.add(optionId);
      }
    });
  }

  Future<void> _submitVote(String pollId) async {
    final selectedOptions = _selectedPollOptions[pollId] ?? [];
    if (selectedOptions.isEmpty) return;

    try {
      await _pollService.voteInPoll(
        pollId: pollId,
        optionIds: selectedOptions,
        userId: widget.currentUser.id,
      );

      await _loadPolls();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vote submitted successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to submit vote: $e')));
    }
  }

  Future<void> _addComment(String announcementId, String comment) async {
    try {
      final newComment = Comment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        authorId: widget.currentUser.id,
        authorName: widget.currentUser.name,
        authorImageUrl: widget.currentUser.profileImage,
        content: comment,
        createdAt: DateTime.now(),
      );

      await _announcementService.addComment(
        announcementId: announcementId,
        comment: newComment,
      );

      setState(() {
        final announcementIndex = _announcements.indexWhere(
          (a) => a.id == announcementId,
        );
        if (announcementIndex != -1) {
          final updatedAnnouncement = _announcements[announcementIndex]
              .copyWith(
                comments: [
                  ..._announcements[announcementIndex].comments,
                  newComment,
                ],
                updatedAt: DateTime.now(),
              );
          _announcements[announcementIndex] = updatedAnnouncement;
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to add comment: $e')));
    }
  }

  Future<void> _markAnnouncementAsRead(String announcementId) async {
    try {
      await _announcementService.markAsRead(
        announcementId,
        widget.currentUser.id,
      );

      setState(() {
        final index = _announcements.indexWhere((a) => a.id == announcementId);
        if (index != -1 &&
            !_announcements[index].readBy.contains(widget.currentUser.id)) {
          final updatedReadBy = [
            ..._announcements[index].readBy,
            widget.currentUser.id,
          ];
          _announcements[index] = _announcements[index].copyWith(
            readBy: updatedReadBy,
          );
        }
      });
    } catch (e) {
      print('Error marking announcement as read: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to mark as read')));
    }
  }

  void _refreshData() {
    setState(() {
      _isLoading = true;
    });
    _loadInitialData();
  }

  void _navigateToCreatePoll() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CreatePollScreen(currentUser: widget.currentUser),
      ),
    );

    if (result == true) {
      await _loadPolls();
    }
  }

  bool get _isAdmin =>
      widget.currentUser.role == 'admin' ||
      widget.currentUser.role == 'super_admin';

  void _navigateToCreateAnnouncement() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            CreateAnnouncementScreen(currentUser: widget.currentUser),
      ),
    );
  }

  Widget? _buildFloatingActionButton() {
    if (_tabController.index == 0 && _isAdmin) {
      return FloatingActionButton(
        onPressed: _navigateToCreateAnnouncement,
        child: const Icon(Icons.add),
        tooltip: 'Create New Announcement',
      );
    } else if (_tabController.index == 1) {
      return FloatingActionButton(
        onPressed: _navigateToCreatePoll,
        child: const Icon(Icons.add),
        tooltip: 'Create New Poll',
      );
    }
    // No FAB for Mentions tab (index 2)
    return null;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading activity feed...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Feed'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          // CHANGED: Added 3rd tab for Mentions
          tabs: const [
            Tab(icon: Icon(Icons.announcement), text: 'Announcements'),
            Tab(icon: Icon(Icons.poll), text: 'Polls'),
            Tab(icon: Icon(Icons.alternate_email), text: 'Mentions'), // NEW TAB
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        // CHANGED: Added 3rd child for Mentions
        children: [
          _buildAnnouncementsTab(),
          _buildPollsTab(),
          MentionFeedPage(showAppBar: false, currentUser: widget.currentUser),
          // NEW TAB CONTENT
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  // YOUR EXISTING ANNOUNCEMENTS TAB - COMPLETELY UNCHANGED
  Widget _buildAnnouncementsTab() {
    return StreamBuilder<List<Announcement>>(
      stream: _announcementService.getAnnouncements(
        userId: widget.currentUser.id,
        userDepartments: widget.currentUser.department.split(','),
        userTeams: widget.currentUser.teams,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.announcement, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  _isAdmin ? 'No announcements yet' : 'No announcements',
                  style: const TextStyle(fontSize: 16),
                ),
                if (_isAdmin) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Tap the + button to create your first announcement!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ],
            ),
          );
        }

        final announcements = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async {},
          child: ListView.builder(
            itemCount: announcements.length,
            itemBuilder: (context, index) {
              final announcement = announcements[index];
              return AnnouncementCard(
                announcement: announcement,
                currentUser: widget.currentUser,
                isExpanded: _expandedAnnouncements.contains(announcement.id),
                onToggleExpansion: () =>
                    _toggleAnnouncementExpansion(announcement.id),
                onRead: () => _markAnnouncementAsRead(announcement.id),
                onAddComment: (comment) =>
                    _addComment(announcement.id, comment),
              );
            },
          ),
        );
      },
    );
  }

  // YOUR EXISTING POLLS TAB - COMPLETELY UNCHANGED
  Widget _buildPollsTab() {
    if (_polls.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.poll, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No active polls'),
            SizedBox(height: 8),
            Text(
              'Tap the + button to create your first poll!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPolls,
      child: ListView.builder(
        itemCount: _polls.length,
        itemBuilder: (context, index) {
          final poll = _polls[index];
          return PollCard(
            poll: poll,
            currentUser: widget.currentUser,
            selectedOptions: _selectedPollOptions[poll.id] ?? [],
            onOptionSelected: (optionId) => _togglePollOption(
              poll.id,
              optionId,
              poll.allowMultipleSelections,
            ),
            onSubmitVote: () => _submitVote(poll.id),
          );
        },
      ),
    );
  }

  Future<void> _debugAnnouncements() async {
    try {
      print('🔍 DEBUGGING ANNOUNCEMENTS...');
      print('User ID: ${widget.currentUser.id}');
      print('User Departments: ${widget.currentUser.department.split(',')}');
      print('User Teams: ${widget.currentUser.teams}');

      final snapshot = await FirebaseFirestore.instance
          .collection('announcements')
          .get();

      print('📊 Total announcements in Firestore: ${snapshot.docs.length}');

      for (final doc in snapshot.docs) {
        final data = doc.data();
        print('---');
        print('Announcement ID: ${doc.id}');
        print('Title: ${data['title']}');
        print('Author: ${data['authorName']}');
        print('Target Departments: ${data['targetDepartments']}');
        print('Target Teams: ${data['targetTeams']}');
        print('Created: ${data['createdAt']}');

        final announcement = Announcement.fromMap(data);
        bool shouldShow = false;

        if (announcement.targetDepartments.isEmpty &&
            announcement.targetTeams.isEmpty) {
          shouldShow = true;
        } else if (announcement.targetDepartments.isNotEmpty) {
          final userDepartments = widget.currentUser.department.split(',');
          shouldShow = userDepartments.any(
            (userDept) => announcement.targetDepartments.contains(userDept),
          );
        } else if (announcement.targetTeams.isNotEmpty) {
          shouldShow = widget.currentUser.teams.any(
            (userTeam) => announcement.targetTeams.contains(userTeam),
          );
        }

        print('Should Show to User: $shouldShow');
      }
    } catch (e) {
      print('❌ Debug error: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

// YOUR EXISTING ANNOUNCEMENT CARD - COMPLETELY UNCHANGED
class AnnouncementCard extends StatefulWidget {
  final Announcement announcement;
  final UserModel currentUser;
  final bool isExpanded;
  final VoidCallback onToggleExpansion;
  final VoidCallback onRead;
  final Function(String) onAddComment;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.currentUser,
    required this.isExpanded,
    required this.onToggleExpansion,
    required this.onRead,
    required this.onAddComment,
  });

  @override
  State<AnnouncementCard> createState() => _AnnouncementCardState();
}

class _AnnouncementCardState extends State<AnnouncementCard> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!widget.announcement.readBy.contains(widget.currentUser.id)) {
        widget.onRead();
      }
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitComment() {
    final comment = _commentController.text.trim();
    if (comment.isNotEmpty) {
      widget.onAddComment(comment);
      _commentController.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    final isRead = announcement.readBy.contains(widget.currentUser.id);
    final isImportant = announcement.isImportant;
    final isExpanded = widget.isExpanded;

    return Card(
      margin: const EdgeInsets.all(8),
      color: isImportant ? Colors.orange[50] : null,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (announcement.isPinned)
                  const Icon(Icons.push_pin, size: 16, color: Colors.orange),
                if (announcement.isPinned) const SizedBox(width: 4),
                if (isImportant)
                  const Icon(Icons.warning, size: 16, color: Colors.orange),
                if (isImportant) const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    announcement.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: isRead ? Colors.grey : Colors.black,
                      decoration: isRead ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                  ),
                  onPressed: widget.onToggleExpansion,
                ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              announcement.content,
              maxLines: isExpanded ? null : 3,
              overflow: isExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundImage: announcement.authorImageUrl != null
                      ? NetworkImage(announcement.authorImageUrl!)
                      : null,
                  child: announcement.authorImageUrl == null
                      ? Text(announcement.authorName[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 8),
                Text(
                  'By ${announcement.authorName}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const Spacer(),
                Text(
                  _formatDate(announcement.createdAt),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),

            if (isExpanded) ...[
              const SizedBox(height: 16),

              if (announcement.comments.isNotEmpty) ...[
                Text(
                  'Comments (${announcement.comments.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ...announcement.comments.map(
                  (comment) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            comment.authorName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(comment.content),
                          const SizedBox(height: 4),
                          Text(
                            _formatDate(comment.createdAt),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: 'Add a comment...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _submitComment,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${date.day}/${date.month}/${date.year}';
  }
}

// YOUR EXISTING POLL CARD - COMPLETELY UNCHANGED
class PollCard extends StatelessWidget {
  final Poll poll;
  final UserModel currentUser;
  final List<String> selectedOptions;
  final Function(String) onOptionSelected;
  final VoidCallback onSubmitVote;

  const PollCard({
    super.key,
    required this.poll,
    required this.currentUser,
    required this.selectedOptions,
    required this.onOptionSelected,
    required this.onSubmitVote,
  });

  @override
  Widget build(BuildContext context) {
    final hasVoted = poll.votedBy.contains(currentUser.id);
    final isExpired = poll.isExpired || poll.isClosed;
    final canVote = !hasVoted && !isExpired;
    final totalVotes = poll.totalVotes;

    return Card(
      margin: const EdgeInsets.all(8),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (poll.isAnonymous)
                  const Icon(
                    Icons.visibility_off,
                    size: 16,
                    color: Colors.grey,
                  ),
                if (poll.isAnonymous) const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    poll.question,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),

            if (poll.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                poll.description,
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
            ],

            const SizedBox(height: 16),

            ...poll.options.map((option) {
              final percentage = totalVotes > 0
                  ? (option.votes / totalVotes * 100)
                  : 0;
              final isSelected = selectedOptions.contains(option.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasVoted || isExpired) ...[
                      Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: percentage / 100,
                              backgroundColor: Colors.grey[200],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isSelected ? Colors.blue : Colors.grey,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 60,
                            child: Text(
                              '${percentage.toStringAsFixed(1)}%',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected ? Colors.blue : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],

                    GestureDetector(
                      onTap: canVote ? () => onOptionSelected(option.id) : null,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected ? Colors.blue : Colors.grey[300]!,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: isSelected
                              ? Colors.blue[50]
                              : Colors.transparent,
                        ),
                        child: Row(
                          children: [
                            Expanded(child: Text(option.text)),
                            if (isSelected)
                              const Icon(Icons.check, color: Colors.blue),
                          ],
                        ),
                      ),
                    ),

                    if (hasVoted || isExpired) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${option.votes} vote${option.votes != 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),

            const SizedBox(height: 16),

            Row(
              children: [
                Text(
                  '$totalVotes total vote${totalVotes != 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const Spacer(),
                if (isExpired)
                  const Text(
                    'Poll closed',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  )
                else if (hasVoted)
                  const Text(
                    'Vote submitted',
                    style: TextStyle(color: Colors.green, fontSize: 12),
                  )
                else
                  Text(
                    'Ends ${_formatDate(poll.expiresAt)}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
              ],
            ),

            if (canVote && selectedOptions.isNotEmpty) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onSubmitVote,
                  child: const Text('Submit Vote'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);

    if (difference.inDays > 0) {
      return 'in ${difference.inDays} day${difference.inDays != 1 ? 's' : ''}';
    } else if (difference.inHours > 0) {
      return 'in ${difference.inHours} hour${difference.inHours != 1 ? 's' : ''}';
    } else {
      return 'soon';
    }
  }
}
