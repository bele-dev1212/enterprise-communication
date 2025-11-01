import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../screens/chat_screen.dart';
import '../models/video_call_model.dart';

class ContactsScreen extends StatefulWidget {
  final UserModel currentUser;
  final bool forMessage;
  final bool forCall;
  final CallType? callType;
  final bool allowMultiple;
  const ContactsScreen({
    super.key,
    required this.currentUser,
    this.forMessage = false,
    this.forCall = false,
    this.allowMultiple = false,
    this.callType,
  });

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  late SharedPreferences prefs;

  @override
  void initState() {
    super.initState();
    _initializePrefs();
    _initializeUsersStream();
  }

  Future<void> _initializePrefs() async {
    prefs = await SharedPreferences.getInstance();
  }

  void _initializeUsersStream() {
    _usersStream = _firestore
        .collection('users')
        .where('id', isNotEqualTo: widget.currentUser.id)
        .snapshots();
  }

  void _searchContacts(String query) {
    setState(() {
      if (query.isEmpty) {
        _isSearching = false;
        _initializeUsersStream();
      } else {
        _isSearching = true;
        _usersStream = _firestore
            .collection('users')
            .where('id', isNotEqualTo: widget.currentUser.id)
            .where('name', isGreaterThanOrEqualTo: query)
            .where('name', isLessThan: query + 'z')
            .snapshots();
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _isSearching = false;
    });
    _initializeUsersStream();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _buildAppBarTitle(),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          // Search icon button
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: _ContactsSearchDelegate(
                  currentUser: widget.currentUser,
                  onUserSelected: _onUserSelected,
                  forMessage: widget.forMessage,
                  forCall: widget.forCall,
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _searchContacts,
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _isSearching
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _usersStream,
              builder: (context, snapshot) {
                // Handle loading state
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Handle error state
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading contacts',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshot.error.toString(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _initializeUsersStream,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                // Handle empty state
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isSearching
                              ? Icons.search_off
                              : Icons.people_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isSearching
                              ? 'No contacts found'
                              : 'No contacts found',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isSearching
                              ? 'Try a different search term'
                              : 'All registered users will appear here',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        if (_isSearching) ...[
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _clearSearch,
                            child: const Text('Clear Search'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                // Process and display users
                final users = snapshot.data!.docs
                    .map((doc) => UserModel.fromMap(doc.data()))
                    .toList();

                // Sort users: online first, then by name
                users.sort((a, b) {
                  if (a.isOnline && !b.isOnline) return -1;
                  if (!a.isOnline && b.isOnline) return 1;
                  return a.name.compareTo(b.name);
                });

                return ListView.builder(
                  itemCount: users.length,
                  padding: const EdgeInsets.all(8),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      elevation: 1,
                      child: ListTile(
                        leading: _buildUserAvatar(user),
                        title: Text(
                          user.name,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${user.department} • ${user.position}'),
                            const SizedBox(height: 2),
                            _buildUserStatus(user),
                          ],
                        ),
                        trailing: _buildTrailingWidget(user),
                        onTap: () => _onUserSelected(user),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBarTitle() {
    if (widget.forCall) {
      return const Text('Select Contact for Call');
    } else if (widget.forMessage) {
      return const Text('Select Contact for Chat');
    } else {
      return const Text('Contacts');
    }
  }

  Widget _buildUserAvatar(UserModel user) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundImage: user.profileImage != null
              ? NetworkImage(user.profileImage!)
              : null,
          backgroundColor: Colors.blue[100],
          child: user.profileImage == null
              ? Text(
                  user.name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                )
              : null,
        ),
        // Online indicator
        if (user.isOnline)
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
      ],
    );
  }

  Widget _buildUserStatus(UserModel user) {
    return Row(
      children: [
        Icon(
          Icons.circle,
          size: 8,
          color: user.isOnline ? Colors.green : Colors.grey,
        ),
        const SizedBox(width: 4),
        Text(
          user.isOnline
              ? 'Online'
              : 'Last seen ${_formatLastSeen(user.lastSeen)}',
          style: TextStyle(
            fontSize: 12,
            color: user.isOnline ? Colors.green : Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildTrailingWidget(UserModel user) {
    if (widget.forCall) {
      return IconButton(
        icon: const Icon(Icons.video_call, color: Colors.blue),
        tooltip: 'Start video call',
        onPressed: () => _onUserSelected(user),
      );
    } else if (widget.forMessage) {
      return IconButton(
        icon: const Icon(Icons.message, color: Colors.green),
        tooltip: 'Send message',
        onPressed: () => _onUserSelected(user),
      );
    } else {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: user.isOnline ? Colors.green : Colors.grey,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            user.status,
            style: TextStyle(
              color: user.isOnline ? Colors.green : Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      );
    }
  }

  void _onUserSelected(UserModel user) {
    if (widget.forCall) {
      // Return the selected user for call
      Navigator.pop(context, user);
    } else if (widget.forMessage) {
      // Start chat with this user
      _startChat(user);
    } else {
      // Show user profile or other action
      _showUserProfile(user);
    }
  }

  void _startChat(UserModel otherUser) {
    // TODO: Implement chat creation logic
    print('Starting chat with ${otherUser.name}');

    // For now, just go back and show a message
    Navigator.pop(context);

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Chat with ${otherUser.name} started'),
        duration: const Duration(seconds: 2),
      ),
    );

    // In the future, you would navigate to the chat screen:
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          currentUser: widget.currentUser,
          otherUser: otherUser,
          currentUserId: widget.currentUser.id,
          chatRoomId: '',
          prefs: prefs,
          onLogout: () {},
        ),
      ),
    );
  }

  void _showUserProfile(UserModel user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            _buildUserAvatar(user),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                user.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildProfileItem('Department', user.department),
              _buildProfileItem('Position', user.position),
              _buildProfileItem('Email', user.email),
              if (user.phone.isNotEmpty) _buildProfileItem('Phone', user.phone),
              if (user.location.isNotEmpty)
                _buildProfileItem('Location', user.location),
              _buildProfileItem('Status', user.status),
              _buildProfileItem(
                'Availability',
                user.isOnline ? 'Online' : 'Offline',
              ),
              if (user.skills.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Skills:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: user.skills
                      .map(
                        (skill) => Chip(
                          label: Text(skill),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (widget.forCall || widget.forMessage)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Close profile dialog
                _onUserSelected(user); // Select the user
              },
              child: Text(widget.forCall ? 'Start Call' : 'Start Chat'),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(child: Text(value.isEmpty ? 'Not specified' : value)),
        ],
      ),
    );
  }

  String _formatLastSeen(DateTime lastSeen) {
    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inMinutes < 1) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return 'on ${lastSeen.day}/${lastSeen.month}/${lastSeen.year}';
    }
  }

  @override
  void dispose() {
    // Cancel all timers, controllers, subscriptions FIRST
    // _timer?.cancel();
    // _animationController?.dispose();
    // _streamSubscription?.cancel();

    // Dispose all text controllers
    _searchController.dispose();

    // Then call super.dispose()
    super.dispose();
  }
}

// Search delegate for advanced search
class _ContactsSearchDelegate extends SearchDelegate<String> {
  final UserModel currentUser;
  final Function(UserModel) onUserSelected;
  final bool forMessage;
  final bool forCall;

  _ContactsSearchDelegate({
    required this.currentUser,
    required this.onUserSelected,
    required this.forMessage,
    required this.forCall,
  });

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, '');
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    final usersStream = FirebaseFirestore.instance
        .collection('users')
        .where('id', isNotEqualTo: currentUser.id)
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThan: query + 'z')
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: usersStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No contacts found',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        final users = snapshot.data!.docs
            .map((doc) => UserModel.fromMap(doc.data()))
            .toList();

        users.sort((a, b) => a.name.compareTo(b.name));

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage: user.profileImage != null
                    ? NetworkImage(user.profileImage!)
                    : null,
                child: user.profileImage == null
                    ? Text(user.name[0].toUpperCase())
                    : null,
              ),
              title: Text(user.name),
              subtitle: Text('${user.department} • ${user.position}'),
              trailing: forCall
                  ? const Icon(Icons.video_call, color: Colors.blue)
                  : forMessage
                  ? const Icon(Icons.message, color: Colors.green)
                  : null,
              onTap: () {
                onUserSelected(user);
                close(context, '');
              },
            );
          },
        );
      },
    );
  }
}
