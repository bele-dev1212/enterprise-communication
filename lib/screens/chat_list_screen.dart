import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';
import '../services/chat_service.dart';
import '../services/channel_service.dart';
import 'chat_screen.dart';
import '../screens/contact_screen.dart';
import '../screens/channel_browser_screen.dart';
import '../widgets/enterprise_search_delegate.dart';
import '../models/message_model.dart';
import '../repositories/user_repository.dart';
import 'project_browser_screen.dart';

class ChatListScreen extends StatefulWidget {
  final UserModel user;
  final SharedPreferences prefs; // Added prefs parameter

  const ChatListScreen({
    super.key,
    required this.user,
    required this.prefs, // Added prefs parameter
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final ChatService _chatService = ChatService();
  final ChannelService _channelService = ChannelService();
  String _searchQuery = '';
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chatService.debugUserChatRooms(widget.user.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chats'),
          bottom: TabBar(
            onTap: (index) {
              setState(() {
                _selectedTabIndex = index;
              });
            },
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Channels'),
              Tab(text: 'Projects'),
              Tab(text: 'Direct'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => _showSearch(context),
            ),
            IconButton(
              icon: const Icon(Icons.add_comment),
              onPressed: _startNewChat,
            ),
            IconButton(
              icon: const Icon(Icons.group),
              onPressed: _browseChannels,
            ),
            IconButton(
              icon: const Icon(Icons.assignment),
              onPressed: _browseProjects,
            ),
          ],
        ),
        body: Column(
          children: [
            _buildQuickSearchBar(),
            Expanded(child: _buildChatList()),
          ],
        ),
        floatingActionButton: _buildFloatingActionButton(),
      ),
    );
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) return 'Unknown date';
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    if (difference.inDays == 0) return 'Today';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  Widget _buildDetailItem({required IconData icon, required String label}) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildChatStats() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildDetailItem(
                icon: Icons.chat_bubble,
                label:
                    '${_formatDate(DateTime.now().subtract(Duration(hours: 2)))}',
              ),
              _buildDetailItem(
                icon: Icons.group,
                label:
                    '${_formatDate(DateTime.now().subtract(Duration(days: 1)))}',
              ),
              _buildDetailItem(
                icon: Icons.workspaces,
                label:
                    '${_formatDate(DateTime.now().subtract(Duration(days: 3)))}',
              ),
              _buildDetailItem(
                icon: Icons.person,
                label:
                    '${_formatDate(DateTime.now().subtract(Duration(days: 5)))}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search conversations...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onTap: () => _showSearch(context),
        readOnly: true,
      ),
    );
  }

  Widget _buildChatList() {
    return StreamBuilder<List<ChatRoom>>(
      stream: _getStreamForCurrentTab(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Error loading conversations',
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () {
                    setState(() {});
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final chatRooms = snapshot.data ?? [];

        if (chatRooms.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          itemCount: chatRooms.length,
          padding: const EdgeInsets.only(bottom: 80),
          itemBuilder: (context, index) {
            final chatRoom = chatRooms[index];
            return _buildChatListItem(chatRoom);
          },
        );
      },
    );
  }

  Stream<List<ChatRoom>> _getStreamForCurrentTab() {
    if (_searchQuery.isNotEmpty) {
      return _chatService.searchChatRooms(
        userId: widget.user.id,
        query: _searchQuery,
      );
    }

    switch (_selectedTabIndex) {
      case 0: // All
        return _chatService.getChatRooms(widget.user.id).asyncMap((chatRooms) {
          // ✅ FIXED: Filter out archived and deleted chats
          return chatRooms.where((chatRoom) {
            final isArchived =
                chatRoom.archivedBy?.contains(widget.user.id) ?? false;
            final isDeleted =
                chatRoom.deletedBy?.contains(widget.user.id) ?? false;
            final isParticipant = chatRoom.participants.contains(
              widget.user.id,
            );

            return isParticipant && !isArchived && !isDeleted;
          }).toList();
        });

      case 1: // Channels
        return _chatService.getChatRooms(widget.user.id).asyncMap((chatRooms) {
          return chatRooms.where((chat) {
            final isArchived =
                chat.archivedBy?.contains(widget.user.id) ?? false;
            final isDeleted = chat.deletedBy?.contains(widget.user.id) ?? false;
            final isParticipant = chat.participants.contains(widget.user.id);

            return chat.isDepartmentChannel &&
                isParticipant &&
                !isArchived &&
                !isDeleted;
          }).toList();
        });

      case 2: // Projects
        return _chatService.getChatRooms(widget.user.id).asyncMap((chatRooms) {
          return chatRooms.where((chat) {
            final isArchived =
                chat.archivedBy?.contains(widget.user.id) ?? false;
            final isDeleted = chat.deletedBy?.contains(widget.user.id) ?? false;
            final isParticipant = chat.participants.contains(widget.user.id);

            return chat.isProjectTeam &&
                isParticipant &&
                !isArchived &&
                !isDeleted;
          }).toList();
        });

      case 3: // Direct
        return _chatService.getChatRooms(widget.user.id).asyncMap((chatRooms) {
          return chatRooms.where((chat) {
            final isArchived =
                chat.archivedBy?.contains(widget.user.id) ?? false;
            final isDeleted = chat.deletedBy?.contains(widget.user.id) ?? false;
            final isParticipant = chat.participants.contains(widget.user.id);

            return !chat.isGroup &&
                chat.isDepartmentChannel != true &&
                chat.isProjectTeam != true &&
                isParticipant &&
                !isArchived &&
                !isDeleted;
          }).toList();
        });

      default:
        return _chatService.getChatRooms(widget.user.id);
    }
  }

  Widget _buildEmptyState() {
    String title;
    String message;
    IconData icon;
    List<Widget> actions = [];

    switch (_selectedTabIndex) {
      case 0: // All
        title = _searchQuery.isEmpty
            ? 'No conversations yet'
            : 'No conversations found';
        message = _searchQuery.isEmpty
            ? 'Start a new conversation by tapping the + button'
            : 'Try searching with different keywords';
        icon = Icons.chat_bubble_outline;
        if (_searchQuery.isEmpty) {
          actions.add(
            ElevatedButton.icon(
              onPressed: _startNewChat,
              icon: const Icon(Icons.message),
              label: const Text('Start New Chat'),
            ),
          );
        }
        break;
      case 1: // Channels
        title = 'No Department Channels';
        message = 'You are not a member of any department channels yet.';
        icon = Icons.business_center;
        actions.addAll([
          ElevatedButton.icon(
            onPressed: _browseChannels,
            icon: const Icon(Icons.explore),
            label: const Text('Browse Channels'),
          ),
        ]);
        break;
      case 2: // Projects
        title = 'No Project Teams';
        message = 'You are not a member of any project teams yet.';
        icon = Icons.assignment;
        actions.addAll([
          ElevatedButton.icon(
            onPressed: _browseProjects,
            icon: const Icon(Icons.explore),
            label: const Text('Browse Projects'),
          ),
        ]);
        break;
      case 3: // Direct
        title = 'No Direct Messages';
        message = 'Start a direct conversation with someone.';
        icon = Icons.person;
        actions.add(
          ElevatedButton.icon(
            onPressed: _startNewChat,
            icon: const Icon(Icons.message),
            label: const Text('Start Chat'),
          ),
        );
        break;
      default:
        title = 'No conversations';
        message = 'Start a new conversation';
        icon = Icons.chat_bubble_outline;
    }

    if (_searchQuery.isNotEmpty) {
      actions.add(
        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              _searchQuery = '';
            });
          },
          icon: const Icon(Icons.clear),
          label: const Text('Clear Search'),
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 24),
          ...actions,
        ],
      ),
    );
  }

  Widget _buildChatListItem(ChatRoom chatRoom) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      elevation: 1,
      child: ListTile(
        leading: _buildChatAvatar(chatRoom),
        title: _buildChatTitle(chatRoom),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            _buildLastMessage(chatRoom),
            const SizedBox(height: 4),
            _buildChatMetadata(chatRoom),
          ],
        ),
        trailing: _buildChatTrailing(chatRoom),
        onTap: () => _openChat(chatRoom),
        onLongPress: () => _showChatOptions(chatRoom),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildChatTitle(ChatRoom chatRoom) {
    if (_searchQuery.isEmpty) {
      return Row(
        children: [
          if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
            Icon(chatRoom.typeIcon, size: 16, color: chatRoom.typeColor),
          if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
            const SizedBox(width: 6),
          Expanded(
            child: Text(
              chatRoom.name,
              style: const TextStyle(fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    final title = chatRoom.name;
    final query = _searchQuery.toLowerCase();
    final index = title.toLowerCase().indexOf(query);

    if (index == -1) {
      return Row(
        children: [
          if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
            Icon(chatRoom.typeIcon, size: 16, color: chatRoom.typeColor),
          if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
            const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
          Icon(chatRoom.typeIcon, size: 16, color: chatRoom.typeColor),
        if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
          const SizedBox(width: 6),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w500,
              ),
              children: [
                TextSpan(text: title.substring(0, index)),
                TextSpan(
                  text: title.substring(index, index + query.length),
                  style: const TextStyle(
                    backgroundColor: Colors.yellow,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(text: title.substring(index + query.length)),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildLastMessage(ChatRoom chatRoom) {
    final lastMessage = chatRoom.lastMessage ?? 'No messages yet';

    if (_searchQuery.isEmpty) {
      return Text(
        lastMessage,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.grey[600], fontSize: 14),
      );
    }

    final query = _searchQuery.toLowerCase();
    final index = lastMessage.toLowerCase().indexOf(query);

    if (index == -1) {
      return Text(
        lastMessage,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.grey[600], fontSize: 14),
      );
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(color: Colors.grey[600], fontSize: 14),
        children: [
          TextSpan(text: lastMessage.substring(0, index)),
          TextSpan(
            text: lastMessage.substring(index, index + query.length),
            style: const TextStyle(
              backgroundColor: Colors.yellow,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          TextSpan(text: lastMessage.substring(index + query.length)),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildChatAvatar(ChatRoom chatRoom) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: _getAvatarColor(chatRoom),
          backgroundImage: chatRoom.groupImage != null
              ? CachedNetworkImageProvider(chatRoom.groupImage!)
              : null,
          child: chatRoom.groupImage == null
              ? _buildAvatarContent(chatRoom)
              : null,
        ),
        if (!chatRoom.isGroup && _isOtherUserOnline(chatRoom))
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: chatRoom.typeColor,
                shape: BoxShape.circle,
              ),
              child: Icon(chatRoom.typeIcon, size: 12, color: Colors.white),
            ),
          ),
        if (chatRoom.isGroup &&
            !chatRoom.isDepartmentChannel &&
            !chatRoom.isProjectTeam)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.group, size: 12, color: Colors.white),
            ),
          ),
      ],
    );
  }

  Color _getAvatarColor(ChatRoom chatRoom) {
    if (chatRoom.isDepartmentChannel) return Colors.orange[100]!;
    if (chatRoom.isProjectTeam) return Colors.purple[100]!;
    if (chatRoom.isGroup) return Colors.green[100]!;
    return Colors.blue[100]!;
  }

  Widget _buildAvatarContent(ChatRoom chatRoom) {
    if (chatRoom.isDepartmentChannel) {
      return Icon(Icons.business_center, color: Colors.orange);
    } else if (chatRoom.isProjectTeam) {
      return Icon(Icons.assignment, color: Colors.purple);
    } else if (chatRoom.isGroup) {
      return Icon(Icons.group, color: Colors.green);
    } else {
      return Text(
        chatRoom.name[0].toUpperCase(),
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      );
    }
  }

  String _formatLastMessageTime(DateTime? dateTime) {
    if (dateTime == null) return 'No messages';

    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) return 'Now';
    if (difference.inHours < 1) return '${difference.inMinutes}m';
    if (difference.inDays < 1) return '${difference.inHours}h';
    if (difference.inDays < 7) return '${difference.inDays}d';

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  Widget _buildChatMetadata(ChatRoom chatRoom) {
    return Row(
      children: [
        Icon(
          Icons.circle,
          size: 8,
          color: _hasUnreadMessages(chatRoom)
              ? Colors.blue
              : Colors.transparent,
        ),
        const SizedBox(width: 4),
        Text(
          _formatLastMessageTime(chatRoom.lastMessageTime),
          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
        ),
        const SizedBox(width: 8),
        if (chatRoom.isDepartmentChannel)
          Row(
            children: [
              Icon(Icons.business_center, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 2),
              Text(
                'Channel',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          )
        else if (chatRoom.isProjectTeam)
          Row(
            children: [
              Icon(Icons.assignment, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 2),
              Text(
                chatRoom.projectStatus,
                style: TextStyle(
                  fontSize: 12,
                  color: _getProjectStatusColor(chatRoom),
                ),
              ),
            ],
          )
        else if (chatRoom.isGroup)
          Row(
            children: [
              Icon(Icons.people, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 2),
              Text(
                '${chatRoom.participants.length}',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        if (chatRoom.isProjectTeam && chatRoom.hasDeadline)
          Row(
            children: [
              const SizedBox(width: 8),
              Icon(Icons.calendar_today, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 2),
              Text(
                chatRoom.deadlineStatus,
                style: TextStyle(
                  fontSize: 12,
                  color: chatRoom.isOverdue() ? Colors.red : Colors.grey[500],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Color _getProjectStatusColor(ChatRoom chatRoom) {
    switch (chatRoom.projectStatus) {
      case 'Active':
        return Colors.green;
      case 'Overdue':
        return Colors.red;
      case 'Completed':
        return Colors.blue;
      default:
        return Colors.grey[500]!;
    }
  }

  Widget _buildChatTrailing(ChatRoom chatRoom) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_hasUnreadMessages(chatRoom))
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${chatRoom.unreadCount}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.more_vert, size: 20),
          onPressed: () => _showChatOptions(chatRoom),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }

  Widget _buildFloatingActionButton() {
    if (_selectedTabIndex == 1) {
      return FloatingActionButton(
        heroTag: "fab_channels",
        onPressed: _browseChannels,
        child: const Icon(Icons.explore),
      );
    } else if (_selectedTabIndex == 2) {
      return FloatingActionButton(
        heroTag: "fab_projects",
        onPressed: _browseProjects,
        child: const Icon(Icons.explore),
      );
    } else {
      return FloatingActionButton(
        heroTag: "fab_new_chat",
        onPressed: _startNewChat,
        child: const Icon(Icons.message),
      );
    }
  }

  void _browseProjects() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProjectBrowserScreen(
          currentUser: widget.user,
          prefs: widget.prefs,
          // Fixed: passing prefs to ProjectBrowserScreen
        ),
      ),
    );
  }

  bool _isOtherUserOnline(ChatRoom chatRoom) {
    return false;
  }

  bool _hasUnreadMessages(ChatRoom chatRoom) {
    return false;
  }

  void _openChat(ChatRoom chatRoom) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      UserModel? otherUser;

      // PERMANENT FIX: Always ensure user is a proper member of channels
      if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam) {
        print('🔧 Ensuring user is member of channel: ${chatRoom.name}');

        // Always add user to channel with proper role
        await _channelService.addUserToChannel(
          channelId: chatRoom.id,
          userId: widget.user.id,
          userName: widget.user.name,
        );

        print('✅ User ensured as channel member');
      }

      // For direct messages (not groups), find the other user
      if (!chatRoom.isGroup &&
          !chatRoom.isDepartmentChannel &&
          !chatRoom.isProjectTeam) {
        // Find the other participant (not the current user)
        final otherParticipantIds = chatRoom.participants
            .where((id) => id != widget.user.id)
            .toList();

        if (otherParticipantIds.isNotEmpty) {
          final otherParticipantId = otherParticipantIds.first;
          otherUser = await UserRepository().getUserById(otherParticipantId);

          if (otherUser == null) {
            print('❌ Could not fetch user data for ID: $otherParticipantId');
          } else {
            print('✅ Loaded other user: ${otherUser.name}');
          }
        }
      }

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // ✅ FIXED: Use push with proper navigation
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chatRoom: chatRoom,
              chatRoomId: chatRoom.id,
              currentUserId: widget.user.id,
              currentUser: widget.user,
              otherUser: otherUser,
              prefs: widget.prefs, // Fixed: using widget.prefs
              onLogout: () {},
            ),
          ),
        ).then((_) {
          // This ensures we're back to ChatListScreen when returning
          print('✅ Returned to ChatListScreen from ChatScreen');
        });
      }
    } catch (e) {
      // Close loading dialog on error
      if (mounted) Navigator.pop(context);

      print('❌ Error opening chat: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
    }
  }

  void _startNewChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ContactsScreen(currentUser: widget.user, forMessage: true),
      ),
    );
  }

  void _browseChannels() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChannelBrowserScreen(
          currentUser: widget.user,
          prefs: widget.prefs, // Fixed: passing prefs to ChannelBrowserScreen
        ),
      ),
    );
  }

  void _showSearch(BuildContext context) {
    showSearch<String>(
      context: context,
      delegate: EnterpriseSearchDelegate(
        chatService: _chatService,
        currentUser: widget.user,
        onChatSelected: _openChat,
        onMessageSelected: (message) {
          _openChatWithMessageHighlight(message);
        },
      ),
    ).then((value) {
      if (value != null) {}
    });
  }

  void _openChatWithMessageHighlight(Message message) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          chatRoom: ChatRoom(
            id: message.chatId ?? '',
            name: '',
            participants: [],
            isGroup: false,
            createdAt: DateTime.now(),
            lastMessageTime: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
          chatRoomId: message.content,
          currentUserId: widget.user.id,
          currentUser: widget.user,
          highlightMessageId: message.id,
          prefs: widget.prefs, // Fixed: using widget.prefs
          onLogout: () {},
        ),
      ),
    );
  }

  void _showChatOptions(ChatRoom chatRoom) {
    // ✅ FIXED: Use the correct methods to check pin/mute status
    final isPinned = chatRoom.isPinnedBy(widget.user.id);
    final isMuted = chatRoom.isMutedBy(widget.user.id);
    final isArchived = chatRoom.isArchivedBy(widget.user.id);

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pin/Unpin Option
            ListTile(
              leading: Icon(
                isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                color: isPinned ? Colors.blue : null,
              ),
              title: Text(isPinned ? 'Unpin conversation' : 'Pin conversation'),
              subtitle: isPinned ? Text('Pinned conversation') : null,
              onTap: () {
                Navigator.pop(context);
                _togglePinConversation(chatRoom, !isPinned);
              },
            ),

            // Mute/Unmute Option
            ListTile(
              leading: Icon(
                isMuted ? Icons.notifications_off : Icons.notifications,
                color: isMuted ? Colors.orange : null,
              ),
              title: Text(
                isMuted ? 'Unmute notifications' : 'Mute notifications',
              ),
              subtitle: isMuted ? Text('Notifications muted') : null,
              onTap: () {
                Navigator.pop(context);
                _toggleMuteConversation(chatRoom, !isMuted);
              },
            ),

            // Search Option
            ListTile(
              leading: const Icon(Icons.search),
              title: const Text('Search in conversation'),
              onTap: () {
                Navigator.pop(context);
                _searchInConversation(chatRoom);
              },
            ),

            // Channel/Team Info
            if (chatRoom.isDepartmentChannel || chatRoom.isProjectTeam)
              ListTile(
                leading: Icon(chatRoom.typeIcon, color: chatRoom.typeColor),
                title: Text('${chatRoom.typeDisplayName} Info'),
                onTap: () {
                  Navigator.pop(context);
                  _showChannelTeamInfo(chatRoom);
                },
              ),

            // Group Info
            if (chatRoom.isGroup &&
                !chatRoom.isDepartmentChannel &&
                !chatRoom.isProjectTeam)
              ListTile(
                leading: const Icon(Icons.group),
                title: const Text('Group info'),
                onTap: () {
                  Navigator.pop(context);
                  _showGroupInfo(chatRoom);
                },
              ),

            // Leave Option (for channels and teams where user is not admin)
            if ((chatRoom.isDepartmentChannel || chatRoom.isProjectTeam) &&
                !chatRoom.isUserAdmin(widget.user.id))
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.red),
                title: const Text('Leave', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _showLeaveConfirmation(chatRoom);
                },
              ),

            // Delete/Restore Option
            ListTile(
              leading: Icon(
                isArchived ? Icons.unarchive : Icons.delete,
                color: Colors.red,
              ),
              title: Text(
                isArchived ? 'Restore conversation' : 'Delete conversation',
                style: const TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                if (isArchived) {
                  _restoreConversation(chatRoom);
                } else {
                  _showDeleteConfirmation(chatRoom);
                }
              },
            ),

            // Cancel Option
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _restoreConversation(ChatRoom chatRoom) async {
    try {
      await _chatService.restoreChatRoom(chatRoom.id, widget.user.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Conversation with ${chatRoom.name} restored'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to restore conversation: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _searchInConversation(ChatRoom chatRoom) {
    showSearch(
      context: context,
      delegate: EnterpriseSearchDelegate(
        chatService: _chatService,
        currentUser: widget.user,
        chatRoomId: chatRoom.id,
        onChatSelected: _openChat,
        onMessageSelected: (message) {
          _openChatWithMessageHighlight(message);
        },
      ),
    );
  }

  void _showChannelTeamInfo(ChatRoom chatRoom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(chatRoom.typeDisplayName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${chatRoom.name}'),
            if (chatRoom.description != null)
              Text('Description: ${chatRoom.description}'),
            const SizedBox(height: 8),
            Text('Members: ${chatRoom.participants.length}'),
            if (chatRoom.isProjectTeam && chatRoom.hasDeadline)
              Text('Deadline: ${chatRoom.deadlineStatus}'),
            if (chatRoom.isDepartmentChannel)
              Text('Type: ${chatRoom.channelType}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showLeaveConfirmation(ChatRoom chatRoom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Channel/Team'),
        content: Text('Are you sure you want to leave ${chatRoom.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _leaveChannelTeam(chatRoom);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(ChatRoom chatRoom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Conversation'),
        content: const Text(
          'Are you sure you want to delete this conversation? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteChatRoom(chatRoom);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _togglePinConversation(ChatRoom chatRoom, bool pin) {
    try {
      _chatService.togglePinChatRoom(chatRoom.id, widget.user.id, pin);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pin ? 'Conversation pinned' : 'Conversation unpinned'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to ${pin ? 'pin' : 'unpin'} conversation'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _toggleMuteConversation(ChatRoom chatRoom, bool mute) {
    try {
      _chatService.toggleMuteChatRoom(chatRoom.id, widget.user.id, mute);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mute ? 'Conversation muted' : 'Conversation unmuted'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to ${mute ? 'mute' : 'unmute'} conversation'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _leaveChannelTeam(ChatRoom chatRoom) async {
    try {
      if (chatRoom.isDepartmentChannel) {
        await _channelService.leaveDepartmentChannel(
          channelId: chatRoom.id,
          userId: widget.user.id,
          userName: widget.user.name,
        );
      } else if (chatRoom.isProjectTeam) {
        // Add project team leave logic here if needed
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Left ${chatRoom.name}'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to leave ${chatRoom.name}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showGroupInfo(ChatRoom chatRoom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Group Info'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Group: ${chatRoom.name}'),
            const SizedBox(height: 8),
            Text('Participants: ${chatRoom.participants.length}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _deleteChatRoom(ChatRoom chatRoom) async {
    try {
      print('🗑️ Starting deletion for chat room: ${chatRoom.id}');

      // Debug before deletion
      await _chatService.debugChatRoomStatus(chatRoom.id, widget.user.id);

      // ✅ FIXED: Actually call the delete service
      await _chatService.deleteChatRoom(chatRoom.id, widget.user.id);

      // Debug after deletion
      await Future.delayed(Duration(seconds: 2));
      await _chatService.debugChatRoomStatus(chatRoom.id, widget.user.id);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Conversation with ${chatRoom.name} deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              _restoreConversation(chatRoom);
            },
          ),
        ),
      );

      print('✅ Delete completed for chat room: ${chatRoom.id}');
    } catch (e) {
      print('❌ Error deleting chat room: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete conversation: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
  }
}
