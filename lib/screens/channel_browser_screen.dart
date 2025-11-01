import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';
import '../services/channel_service.dart';
import 'chat_screen.dart';

class ChannelBrowserScreen extends StatefulWidget {
  final UserModel currentUser;
  final SharedPreferences prefs; // Added prefs parameter

  const ChannelBrowserScreen({
    super.key,
    required this.currentUser,
    required this.prefs, // Added prefs parameter
  });

  @override
  State<ChannelBrowserScreen> createState() => _ChannelBrowserScreenState();
}

class _ChannelBrowserScreenState extends State<ChannelBrowserScreen> {
  final ChannelService _channelService = ChannelService();
  final List<UserModel> _userList = [];
  final List<String> departments = [
    'Engineering',
    'Marketing',
    'Sales',
    'HR',
    'Design',
    'Support',
  ];
  String _selectedDepartment = 'All';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse Channels'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateChannelDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          _buildFilterBar(),
          // Channel List
          Expanded(child: _buildChannelList()),
        ],
      ),
    );
  }

  UserModel? _getOtherUserFromChannel(ChatRoom channel) {
    // Example implementation - adjust based on your data structure
    final participants = channel.participants;
    final currentUserId = widget.currentUser.id;

    // Find the participant who is NOT the current user
    final otherUserId = participants.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );

    if (otherUserId.isEmpty) return null;

    return _userList.firstWhere(
      (user) => user.id == otherUserId,
      orElse: () => UserModel(
        id: otherUserId,
        email: 'unknown@example.com',
        name: 'Unknown User',
        profileImage: null,
        department: 'Unknown',
        position: 'Unknown',
        isOnline: false,
        lastSeen: DateTime.now(),
        status: 'offline',
        phone: '',
        location: 'Unknown',
        skills: [],
        preferences: {},
        language: 'en',
        teams: [],
        role: 'user',
        imageUrl: null,
        isAdmin: false,
        isActive: true,
      ),
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Search Bar
          TextField(
            decoration: InputDecoration(
              hintText: 'Search channels...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 12),
          // Department Filter
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildDepartmentChip('All'),
                ...departments.map(_buildDepartmentChip),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentChip(String department) {
    final isSelected = _selectedDepartment == department;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(department),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedDepartment = department),
      ),
    );
  }

  Widget _buildChannelList() {
    return StreamBuilder<List<ChatRoom>>(
      stream: _selectedDepartment == 'All'
          ? _channelService.getPublicDepartmentChannels()
          : _channelService.getPublicDepartmentChannels(
              department: _selectedDepartment,
            ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final channels = snapshot.data ?? [];
        final filteredChannels = _searchQuery.isEmpty
            ? channels
            : channels
                  .where(
                    (channel) => channel.name.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
                  )
                  .toList();

        if (filteredChannels.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          itemCount: filteredChannels.length,
          itemBuilder: (context, index) {
            final channel = filteredChannels[index];
            return _buildChannelCard(channel);
          },
        );
      },
    );
  }

  Widget _buildChannelCard(ChatRoom channel) {
    final memberCount = channel.participants.length;
    final isMember = channel.participants.contains(widget.currentUser.id);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: channel.isPrivate
              ? const Icon(Icons.lock, color: Colors.blue)
              : const Icon(Icons.group, color: Colors.blue),
        ),
        title: Row(
          children: [
            Text(
              channel.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (channel.isPrivate)
              const Icon(Icons.lock, size: 16, color: Colors.grey),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(channel.description ?? 'No description'),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.people, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '$memberCount members',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(width: 12),
                Icon(Icons.business, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  channel.settings?['department'] ?? 'General',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        trailing: isMember
            ? OutlinedButton(
                onPressed: () => _openChannel(channel),
                child: const Text('Open'),
              )
            : ElevatedButton(
                onPressed: () => _joinChannel(channel),
                child: const Text('Join'),
              ),
        onTap: () => _showChannelDetails(channel),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.group, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'No channels found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Be the first to create a channel for your department',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _showCreateChannelDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Channel'),
          ),
        ],
      ),
    );
  }

  void _showCreateChannelDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateChannelDialog(
        currentUser: widget.currentUser,
        onChannelCreated: () => setState(() {}),
      ),
    );
  }

  void _joinChannel(ChatRoom channel) async {
    try {
      await _channelService.joinDepartmentChannel(
        channelId: channel.id,
        userId: widget.currentUser.id,
        userName: widget.currentUser.name,
      );

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Joined ${channel.name}')));

      // Open the channel after joining
      _openChannel(channel);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to join: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _openChannel(ChatRoom channel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          chatRoom: channel,
          currentUser: widget.currentUser,
          chatRoomId: channel.id,
          currentUserId: widget.currentUser.id,
          otherUser: _getOtherUserFromChannel(channel),
          highlightMessageId: null,
          prefs: widget.prefs, // Fixed: using widget.prefs
          onLogout: () {},
        ),
      ),
    );
  }

  void _showChannelDetails(ChatRoom channel) {
    showModalBottomSheet(
      context: context,
      builder: (context) => ChannelDetailsSheet(
        channel: channel,
        currentUser: widget.currentUser,
        prefs: widget.prefs, // Fixed: passing prefs to details sheet
        onJoin: () => _joinChannel(channel),
      ),
    );
  }
}

// Create Channel Dialog
class CreateChannelDialog extends StatefulWidget {
  final UserModel currentUser;
  final VoidCallback onChannelCreated;

  const CreateChannelDialog({
    super.key,
    required this.currentUser,
    required this.onChannelCreated,
  });

  @override
  State<CreateChannelDialog> createState() => _CreateChannelDialogState();
}

class _CreateChannelDialogState extends State<CreateChannelDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _channelService = ChannelService();

  String _selectedDepartment = 'Engineering';
  bool _isPrivate = false;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create New Channel'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Channel Name',
                hintText: 'e.g., Engineering Updates',
              ),
              validator: (value) =>
                  value?.isEmpty == true ? 'Name is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Describe the purpose of this channel',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedDepartment,
              items: const [
                DropdownMenuItem(
                  value: 'Engineering',
                  child: Text('Engineering'),
                ),
                DropdownMenuItem(value: 'Marketing', child: Text('Marketing')),
                DropdownMenuItem(value: 'Sales', child: Text('Sales')),
                DropdownMenuItem(value: 'HR', child: Text('HR')),
                DropdownMenuItem(value: 'Design', child: Text('Design')),
                DropdownMenuItem(value: 'Support', child: Text('Support')),
              ],
              onChanged: (value) =>
                  setState(() => _selectedDepartment = value!),
              decoration: const InputDecoration(labelText: 'Department'),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Private Channel'),
              subtitle: const Text('Only invited members can join'),
              value: _isPrivate,
              onChanged: (value) => setState(() => _isPrivate = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _createChannel,
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(),
                )
              : const Text('Create Channel'),
        ),
      ],
    );
  }

  Future<void> _createChannel() async {
    if (_formKey.currentState?.validate() != true) return;

    setState(() => _isLoading = true);

    try {
      await _channelService.createDepartmentChannel(
        name: _nameController.text,
        description: _descriptionController.text,
        department: _selectedDepartment,
        initialMembers: [], // Start with just the creator
        isPrivate: _isPrivate,
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onChannelCreated();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Channel "${_nameController.text}" created!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create channel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}

// Channel Details Sheet
class ChannelDetailsSheet extends StatelessWidget {
  final ChatRoom channel;
  final UserModel currentUser;
  final SharedPreferences prefs; // Added prefs parameter
  final VoidCallback onJoin;

  const ChannelDetailsSheet({
    super.key,
    required this.channel,
    required this.currentUser,
    required this.prefs, // Added prefs parameter
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final isMember = channel.participants.contains(currentUser.id);
    final memberCount = channel.participants.length;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.blue[100],
                radius: 30,
                child: channel.isPrivate
                    ? const Icon(Icons.lock, color: Colors.blue, size: 30)
                    : const Icon(Icons.group, color: Colors.blue, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${channel.settings?['department'] ?? 'General'} Department',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (channel.description != null) ...[
            Text(channel.description!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              _buildDetailItem(Icons.people, '$memberCount members'),
              const SizedBox(width: 16),
              _buildDetailItem(
                channel.isPrivate ? Icons.lock : Icons.public,
                channel.isPrivate ? 'Private' : 'Public',
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (!isMember)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onJoin,
                child: const Text('Join Channel'),
              ),
            ),
          if (isMember)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        chatRoom: channel,
                        currentUser: currentUser,
                        chatRoomId: channel.id,
                        currentUserId: currentUser.id,
                        otherUser: _getOtherUser(channel, currentUser),
                        highlightMessageId: null,
                        prefs: prefs, // Fixed: using the passed prefs
                        onLogout: () {},
                      ),
                    ),
                  );
                },
                child: const Text('Open Channel'),
              ),
            ),
        ],
      ),
    );
  }

  UserModel _getOtherUser(ChatRoom channel, UserModel currentUser) {
    // Get participants excluding current user
    final otherUserId = channel.participants.firstWhere(
      (id) => id != currentUser.id,
      orElse: () => 'unknown',
    );

    // Create a basic UserModel (you might need to fetch real user data)
    return UserModel(
      id: otherUserId,
      email: '',
      name: ' User',
      profileImage: null,
      department: 'Unknown',
      position: 'Unknown',
      isOnline: false,
      lastSeen: DateTime.now(),
      status: 'offline',
      phone: '',
      location: 'Unknown',
      skills: [],
      preferences: {},
      language: 'en',
      teams: [],
      role: 'user',
      imageUrl: null,
      isAdmin: false,
      isActive: true,
    );
  }

  Widget _buildDetailItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: Colors.grey[600])),
      ],
    );
  }
}
