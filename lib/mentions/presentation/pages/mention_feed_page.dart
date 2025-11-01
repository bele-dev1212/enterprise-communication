import 'package:enterprise_communication_pro/mentions/data/models/mention_user_model.dart';
import 'package:enterprise_communication_pro/models/user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../cubits/mention_feed_cubit.dart';
import '../widgets/mention_item_widget.dart';
import '../widgets/mention_badge_widget.dart';
import '../../domain/entities/mention.dart';
import '../../domain/entities/mention_user.dart';

/// Main page for displaying the mentions feed
class MentionFeedPage extends StatelessWidget {
  final String? initialFilter;
  final bool showAppBar;
  final UserModel currentUser;
  const MentionFeedPage({
    super.key,
    this.initialFilter,
    this.showAppBar = true,
    required this.currentUser,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MentionFeedCubit()..loadMentions(),
      child: MentionFeedView(
        initialFilter: initialFilter,
        showAppBar: showAppBar,
        currentUser: currentUser,
      ),
    );
  }
}

/// The main view for the mentions feed
class MentionFeedView extends StatefulWidget {
  final String? initialFilter;
  final bool showAppBar;
  final UserModel currentUser;

  const MentionFeedView({
    super.key,
    this.initialFilter,
    this.showAppBar = true,
    required this.currentUser,
  });

  @override
  State<MentionFeedView> createState() => _MentionFeedViewState();
}

class _MentionFeedViewState extends State<MentionFeedView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _messageFocusNode = FocusNode();

  bool _isSearching = false;
  String _currentSearchQuery = '';
  List<MentionUser> _userSuggestions = [];
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _searchController.addListener(_onSearchChanged);
    _loadUserSuggestions();

    if (widget.initialFilter != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<MentionFeedCubit>().searchMentions(widget.initialFilter!);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _messageController.dispose();
    _searchFocusNode.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100) {
      context.read<MentionFeedCubit>().loadMoreMentions();
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query != _currentSearchQuery) {
      _currentSearchQuery = query;
      context.read<MentionFeedCubit>().searchMentions(query);
    }
  }

  // Load users from Firebase for @mentions
  Future<void> _loadUserSuggestions() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .limit(10)
          .get();

      final users = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        return MentionUser(
          id: doc.id,
          name: data['name'] ?? 'Unknown User',
          email: data['email'] ?? '',
          avatarUrl: data['avatarUrl'],
          jobTitle: data['jobTitle'],
          department: data['department'],
          isAvailable: data['isAvailable'] ?? false,
          presence: UserPresence.online,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }).toList();

      setState(() {
        _userSuggestions = users;
      });
    } catch (e) {
      print('Error loading user suggestions: $e');
    }
  }

  // Filter users based on search query
  void _searchUsers(String query) {
    if (query.isEmpty) {
      setState(() {
        _showSuggestions = false;
      });
      return;
    }

    final filteredUsers = _userSuggestions.where((user) {
      return user.name.toLowerCase().contains(query.toLowerCase()) ||
          user.email.toLowerCase().contains(query.toLowerCase());
    }).toList();

    setState(() {
      _userSuggestions = filteredUsers;
      _showSuggestions = true;
    });
  }

  // Insert mention into message
  void _insertMention(MentionUser user) {
    final text = _messageController.text;
    final lastAtPos = text.lastIndexOf('@');

    if (lastAtPos != -1) {
      final newText = '${text.substring(0, lastAtPos)}@${user.name} ';
      _messageController.text = newText;
      _messageController.selection = TextSelection.collapsed(
        offset: newText.length,
      );
    }

    setState(() {
      _showSuggestions = false;
    });
  }

  Future<void> _sendTestMention() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    try {
      // Extract mentioned users from the message
      final mentionedUsers = _extractMentionedUsers(message);

      // Get clean message without @mentions
      final cleanMessage = _getCleanMessage(message);

      // Use ACTUAL current user data from widget.currentUser
      final currentUser = MentionUser(
        id: widget.currentUser.id, // Use actual current user ID
        name: widget.currentUser.name, // Use ACTUAL username, not "You"
        email: widget.currentUser.email,
        avatarUrl: widget.currentUser.imageUrl,
        jobTitle: widget.currentUser.displayRole,
        department: widget.currentUser.department,
        isAvailable: true,
        presence: UserPresence.online,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final mentionData = {
        'id': 'test-${DateTime.now().millisecondsSinceEpoch}',
        'messageId': 'msg-${DateTime.now().millisecondsSinceEpoch}',
        'channelId': 'test-channel',
        'channelName': 'Test Channel',
        'sender': {
          'id': currentUser.id,
          'name': currentUser.name, // ACTUAL username
          'avatarUrl': currentUser.avatarUrl,
          'email': currentUser.email,
        },
        'mentionedUsers': mentionedUsers
            .map(
              (user) => {
                'id': user.id,
                'name': user.name, // ACTUAL mentioned username
                'avatarUrl': user.avatarUrl,
                'email': user.email,
              },
            )
            .toList(),
        'messagePreview': cleanMessage.length > 50
            ? '${cleanMessage.substring(0, 50)}...'
            : cleanMessage,
        'fullMessage': cleanMessage, // Clean text without @mentions
        'type': 'direct',
        'context': 'message',
        'isRead': false,
        'isUrgent': false,
        'timestamp': Timestamp.now(),
        'readAt': null,
        'metadata': {},
        'availableActions': ['reply', 'markRead'],
        'status': 'active',
      };

      await FirebaseFirestore.instance
          .collection('mentions')
          .doc(mentionData['id'] as String)
          .set(mentionData);

      _messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Test mention sent with CORRECT data!')),
      );

      // Refresh mentions
      context.read<MentionFeedCubit>().loadMentions();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ Failed to send mention: $e')));
    }
  }

  // Helper method to extract mentioned users from message
  List<MentionUser> _extractMentionedUsers(String message) {
    final mentions = <MentionUser>[];
    final mentionPattern = RegExp(r'@(\w+)');
    final matches = mentionPattern.allMatches(message);

    for (final match in matches) {
      final username = match.group(1)!;

      // Find the user in suggestions
      final user = _userSuggestions.firstWhere(
        (u) => u.name.toLowerCase() == username.toLowerCase(),
        orElse: () => MentionUser(
          id: 'user-$username', // Fallback ID
          name: username,
          email: '$username@company.com',
          avatarUrl: null,
          jobTitle: 'User',
          department: 'General',
          isAvailable: true,
          presence: UserPresence.online,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      mentions.add(user);
    }

    return mentions;
  }

  String _getCleanMessage(String message) {
    return message.replaceAll(RegExp(r'@\w+\s*'), '').trim();
  }

  // ADD THIS METHOD to get current user
  // Use the actual current user from widget

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar ? _buildAppBar(context) : null,
      body: Column(
        children: [
          if (!widget.showAppBar) _buildSearchBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await context.read<MentionFeedCubit>().refreshMentions();
              },
              child: BlocBuilder<MentionFeedCubit, MentionFeedState>(
                builder: (context, state) {
                  return _buildContent(context, state);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(context),
    );
  }

  // UPDATED: Now the mention composer is inside the main content
  Widget _buildContent(BuildContext context, MentionFeedState state) {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        // Your existing content
        if (state is MentionFeedInitial || state is MentionFeedLoading)
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _buildShimmerLoading(),
              childCount: 10,
            ),
          )
        else if (state is MentionFeedError)
          SliverToBoxAdapter(child: _buildErrorState(context, state))
        else if (state is MentionFeedLoaded)
          _buildLoadedContent(context, state)
        else
          SliverToBoxAdapter(child: Center(child: Text('Unknown state'))),

        // ADDED: @Mention Composer as part of the scrollable content
        SliverToBoxAdapter(child: _buildMentionComposer()),
      ],
    );
  }

  // UPDATED: Build loaded content as sliver
  Widget _buildLoadedContent(BuildContext context, MentionFeedLoaded state) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == 0 && state.isFiltered) {
            return _buildActiveFilters(context, state);
          }
          if (index ==
              (state.isFiltered
                  ? state.mentions.length + 1
                  : state.mentions.length)) {
            return _buildLoadMoreIndicator();
          }

          final mentionIndex = index - (state.isFiltered ? 1 : 0);
          if (mentionIndex < state.mentions.length) {
            final mention = state.mentions[mentionIndex];
            return _buildMentionItem(context, mention, state);
          }

          return SizedBox.shrink();
        },
        childCount:
            (state.isFiltered ? 1 : 0) +
            state.mentions.length +
            (state.hasReachedMax ? 0 : 1),
      ),
    );
  }

  // ADDED: @Mention Composer Widget (now part of scrollable content)
  Widget _buildMentionComposer() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
        color: Colors.grey[50],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.blue, size: 20),
              SizedBox(width: 8),
              Text(
                ' @Mention Feature',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.blue[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '',
                  style: TextStyle(color: Colors.grey[700], fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: _showAllUsers,
                child: Text(
                  'Browse All Users →',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          Text('', style: TextStyle(color: Colors.grey[700], fontSize: 12)),
          SizedBox(height: 10),

          // Message Input
          TextField(
            controller: _messageController,
            focusNode: _messageFocusNode,
            decoration: InputDecoration(
              hintText: 'Type a message... use @ to mention people',
              border: OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(Icons.send, color: Colors.blue),
                onPressed: _sendTestMention,
              ),
            ),
            onChanged: (text) {
              if (text.contains('@')) {
                final query = text.substring(text.lastIndexOf('@') + 1);
                _searchUsers(query);
              } else {
                setState(() {
                  _showSuggestions = false;
                });
              }
            },
          ),

          // User Suggestions
          if (_showSuggestions && _userSuggestions.isNotEmpty) ...[
            SizedBox(height: 8),
            Container(
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
                color: Colors.white,
              ),
              child: ListView.builder(
                itemCount: _userSuggestions.length,
                itemBuilder: (context, index) {
                  final user = _userSuggestions[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue,
                      child: Text(
                        user.name[0],
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(user.name),
                    subtitle: Text(user.email),
                    onTap: () => _insertMention(user),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showAllUsers() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Available Users to Mention'),
        content: Container(
          width: double.maxFinite,
          height: 300,
          child: FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection('users')
                .limit(50)
                .get(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(child: Text('No users found'));
              }

              final users = snapshot.data!.docs;
              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index].data() as Map<String, dynamic>;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue,
                      child: Text(
                        user['name']?[0] ?? '?',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(user['name'] ?? 'Unknown User'),
                    subtitle: Text(
                      '${user['department'] ?? 'No department'} • ${user['jobTitle'] ?? 'No title'}',
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      // Auto-fill the mention
                      final mentionText = '@${user['name']} ';
                      _messageController.text = mentionText;
                      _messageController.selection = TextSelection.collapsed(
                        offset: mentionText.length,
                      );
                      _messageFocusNode.requestFocus();
                    },
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  // REST OF YOUR EXISTING METHODS (UNCHANGED)
  AppBar? _buildAppBar(BuildContext context) {
    final cubit = context.read<MentionFeedCubit>();
    final unreadCount = cubit.currentUnreadCount;

    return AppBar(
      title: _isSearching
          ? _buildSearchField()
          : Row(
              children: [
                const Text('Mentions'),
                if (unreadCount > 0) ...[
                  const SizedBox(width: 8),
                  MentionBadgeWidget.unreadCount(
                    count: unreadCount,
                    size: MentionBadgeSize.small,
                  ),
                ],
              ],
            ),
      actions: _buildAppBarActions(context),
      bottom: _isSearching ? null : _buildFilterTabBar(context),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      child: _buildSearchField(),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      decoration: InputDecoration(
        hintText: 'Search mentions...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _isSearching
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _stopSearching,
              )
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        isDense: true,
      ),
      onChanged: (value) {
        setState(() {
          _isSearching = value.isNotEmpty;
        });
      },
    );
  }

  List<Widget> _buildAppBarActions(BuildContext context) {
    return [
      if (!_isSearching) ...[
        IconButton(icon: const Icon(Icons.search), onPressed: _startSearching),
        _buildFilterMenu(context),
      ],
      if (_isSearching)
        IconButton(
          icon: const Icon(Icons.clear_all),
          onPressed: _clearAllFilters,
        ),
    ];
  }

  PreferredSizeWidget? _buildFilterTabBar(BuildContext context) {
    final cubit = context.read<MentionFeedCubit>();

    return PreferredSize(
      preferredSize: const Size.fromHeight(48),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _buildFilterChip(
              context,
              label: 'All',
              isSelected: !cubit.isLoading && _currentSearchQuery.isEmpty,
              onSelected: (selected) {
                if (selected) _clearAllFilters();
              },
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              context,
              label: 'Unread',
              isSelected: false,
              onSelected: (selected) {
                if (selected) {
                  cubit.showUnreadOnly(true);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required ValueChanged<bool> onSelected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: onSelected,
      backgroundColor: Theme.of(context).colorScheme.surface,
      selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
      labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface,
      ),
      checkmarkColor: Theme.of(context).colorScheme.primary,
    );
  }

  Widget _buildFilterMenu(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.filter_list),
      onSelected: (value) {
        _handleFilterSelection(context, value);
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'unread',
          child: Row(
            children: [
              Icon(Icons.mark_email_unread, size: 20),
              SizedBox(width: 8),
              Text('Unread Only'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'clear',
          child: Row(
            children: [
              Icon(Icons.clear_all, size: 20),
              SizedBox(width: 8),
              Text('Clear Filters'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      itemCount: 10,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: _buildShimmerLoading(),
        );
      },
    );
  }

  Widget _buildShimmerLoading() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.grey,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 120, height: 16, color: Colors.grey),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  height: 14,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, MentionFeedError state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load mentions',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              state.message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                context.read<MentionFeedCubit>().retry();
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, MentionFeedLoaded state) {
    final icon = state.isFiltered ? Icons.search_off : Icons.people_outline;
    final title = state.isFiltered ? 'No mentions found' : 'No mentions yet';
    final subtitle = state.isFiltered
        ? 'Try adjusting your filters or search terms'
        : 'When someone mentions you, it will appear here';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilters(BuildContext context, MentionFeedLoaded state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.filter_alt,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            '${state.mentions.length} mentions',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: _clearAllFilters,
            child: Text(
              'Clear',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMentionItem(
    BuildContext context,
    Mention mention,
    MentionFeedLoaded state,
  ) {
    return MentionItemWidget(
      mention: mention,
      callbacks: MentionItemCallbacks(
        onTap: () => _onMentionTap(context, mention),
        onLongPress: () => _onMentionLongPress(context, mention),
        onAvatarTap: () => _onAvatarTap(context, mention.sender),
        onMarkRead: () => _onMarkRead(context, mention),
        onReply: () => _onReply(context, mention),
        onShare: () => _onShare(context, mention),
        onDelete: () => _onDelete(context, mention),
      ),
    );
  }

  Widget _buildLoadMoreIndicator() {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget? _buildFloatingActionButton(BuildContext context) {
    final cubit = context.read<MentionFeedCubit>();
    final unreadCount = cubit.currentUnreadCount;

    if (unreadCount == 0) return null;

    return FloatingActionButton(
      onPressed: () => _onMarkAllAsRead(context),
      child: Stack(
        children: [
          const Icon(Icons.mark_email_read),
          if (unreadCount > 0)
            Positioned(
              top: 0,
              right: 0,
              child: MentionBadgeWidget.unreadCount(
                count: unreadCount,
                size: MentionBadgeSize.small,
              ),
            ),
        ],
      ),
    );
  }

  void _startSearching() {
    setState(() {
      _isSearching = true;
    });
    _searchFocusNode.requestFocus();
  }

  void _stopSearching() {
    setState(() {
      _isSearching = false;
      _currentSearchQuery = '';
    });
    _searchController.clear();
    _searchFocusNode.unfocus();
    context.read<MentionFeedCubit>().searchMentions('');
  }

  void _clearAllFilters() {
    _searchController.clear();
    _stopSearching();
    context.read<MentionFeedCubit>().clearFilters();
  }

  void _handleFilterSelection(BuildContext context, String value) {
    final cubit = context.read<MentionFeedCubit>();

    switch (value) {
      case 'unread':
        cubit.showUnreadOnly(true);
        break;
      case 'clear':
        _clearAllFilters();
        break;
    }
  }

  // Event handlers
  void _onMentionTap(BuildContext context, Mention mention) {
    if (!mention.isRead) {
      context.read<MentionFeedCubit>().markAsRead(mention.id);
    }
    _showMentionDetails(context, mention);
  }

  void _onMentionLongPress(BuildContext context, Mention mention) {
    // Capture everything we need BEFORE showing any dialogs
    final cubit = context.read<MentionFeedCubit>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.mark_email_read),
                title: const Text('Mark as Read'),
                onTap: () {
                  Navigator.of(context).pop();
                  _onMarkRead(context, mention);
                },
              ),
              ListTile(
                leading: const Icon(Icons.reply),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.of(context).pop();
                  _onReply(context, mention);
                },
              ),
              const Divider(),
              ListTile(
                leading: Icon(
                  Icons.delete,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () {
                  Navigator.of(context).pop(); // Close bottom sheet

                  // Show delete confirmation using the CAPTURED cubit and scaffoldMessenger
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Mention'),
                      content: const Text(
                        'Are you sure you want to delete this mention?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () async {
                            Navigator.of(context).pop(); // Close dialog
                            try {
                              await cubit.deleteMention(mention.id);
                              scaffoldMessenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Mention deleted successfully'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } catch (e) {
                              scaffoldMessenger.showSnackBar(
                                SnackBar(content: Text('Failed to delete: $e')),
                              );
                            }
                          },
                          child: const Text(
                            'Delete',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _onAvatarTap(BuildContext context, MentionUser user) {
    _showUserProfile(context, user);
  }

  void _onMarkRead(BuildContext context, Mention mention) {
    context.read<MentionFeedCubit>().markAsRead(mention.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Marked as read'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onReply(BuildContext context, Mention mention) {
    _showReplyDialog(context, mention);
  }

  void _onShare(BuildContext context, Mention mention) {
    final shareText =
        'Mention from ${mention.sender.name}: ${mention.messagePreview}';
    print('Sharing: $shareText');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mention shared to clipboard'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onDelete(BuildContext context, Mention mention) {
    // Get the cubit BEFORE showing the dialog
    final cubit = context.read<MentionFeedCubit>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Mention'),
          content: const Text(
            'Are you sure you want to delete this mention? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                // Use the cubit variable we captured earlier
                cubit.deleteMention(mention.id);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mention deleted successfully'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _onMarkAllAsRead(BuildContext context) {
    context.read<MentionFeedCubit>().markAllAsRead();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All mentions marked as read'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Helper methods for actions
  Widget _buildMentionActionsSheet(BuildContext context, Mention mention) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.mark_email_read),
            title: const Text('Mark as Read'),
            onTap: () {
              Navigator.of(context).pop();
              _onMarkRead(context, mention);
            },
          ),
          ListTile(
            leading: const Icon(Icons.reply),
            title: const Text('Reply'),
            onTap: () {
              Navigator.of(context).pop();
              _onReply(context, mention);
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () {
              Navigator.of(context).pop();
              _onDelete(context, mention);
            },
          ),
        ],
      ),
    );
  }

  void _showMentionDetails(BuildContext context, Mention mention) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Mention from ${mention.sender.name}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  mention.messagePreview,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                Text(
                  'Time: ${mention.timeAgo}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showUserProfile(BuildContext context, MentionUser user) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(user.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundImage: user.avatarUrl != null
                      ? NetworkImage(user.avatarUrl!)
                      : null,
                  child: user.avatarUrl == null
                      ? Text(user.name[0], style: const TextStyle(fontSize: 20))
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              if (user.jobTitle != null) Text('Position: ${user.jobTitle}'),
              if (user.department != null)
                Text('Department: ${user.department}'),
              if (user.email.isNotEmpty) Text('Email: ${user.email}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showReplyDialog(BuildContext context, Mention mention) {
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Reply to ${mention.sender.name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'Type your reply...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          _submitReply(context, mention, controller.text);
                          Navigator.of(context).pop();
                        },
                        child: const Text('Send Reply'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _submitReply(BuildContext context, Mention mention, String reply) {
    print('Replying to ${mention.id}: $reply');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reply sent'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
