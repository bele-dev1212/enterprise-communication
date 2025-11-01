import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../models/chat_room_model.dart';
import '../models/user_model.dart';

class ChatManagementScreen extends StatefulWidget {
  final UserModel user;
  final AdminService adminService;
  const ChatManagementScreen({
    super.key,
    required this.user,
    required this.adminService,
  });

  @override
  State<ChatManagementScreen> createState() => _ChatManagementScreenState();
}

class _ChatManagementScreenState extends State<ChatManagementScreen> {
  final AdminService _adminService = AdminService();
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search chat rooms...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),

          // Chat Rooms List
          Expanded(
            child: StreamBuilder<List<ChatRoom>>(
              stream: _adminService.getAllChatRooms(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final chatRooms = snapshot.data!;
                final filteredRooms = chatRooms.where((room) {
                  final searchTerm = _searchController.text.toLowerCase();
                  return room.name.toLowerCase().contains(searchTerm);
                }).toList();

                return ListView.builder(
                  itemCount: filteredRooms.length,
                  itemBuilder: (context, index) {
                    final room = filteredRooms[index];
                    return _ChatRoomListItem(
                      chatRoom: room,
                      onArchive: () => _showArchiveDialog(room),
                      onDelete: () => _showDeleteDialog(room),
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

  void _showArchiveDialog(ChatRoom chatRoom) {
    final TextEditingController reasonController = TextEditingController();
    final bool isCurrentlyArchived = (chatRoom.isArchived as bool?) ?? false;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isCurrentlyArchived ? 'Unarchive Chat Room' : 'Archive Chat Room',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Chat Room: ${chatRoom.name}'),
            Text('Participants: ${chatRoom.participants.length}'),
            if (!isCurrentlyArchived) ...[
              const SizedBox(height: 16),
              const Text('Reason for archiving:'),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(hintText: 'Enter reason...'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _adminService.archiveChatRoom(
                  chatRoomId: chatRoom.id,
                  archive: !isCurrentlyArchived,
                  reason: reasonController.text,
                  adminId: widget.user.id,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isCurrentlyArchived
                          ? 'Chat room unarchived successfully'
                          : 'Chat room archived successfully',
                    ),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isCurrentlyArchived
                  ? Colors.green
                  : Colors.orange,
            ),
            child: Text(isCurrentlyArchived ? 'Unarchive' : 'Archive'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(ChatRoom chatRoom) {
    final TextEditingController reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Chat Room'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Chat Room: ${chatRoom.name}'),
            Text('Participants: ${chatRoom.participants.length}'),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone. All messages in this chat room will be permanently deleted.',
              style: TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 16),
            const Text('Reason for deletion:'),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(hintText: 'Enter reason...'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a reason'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              try {
                await _adminService.deleteChatRoom(
                  chatRoomId: chatRoom.id,
                  reason: reasonController.text,
                  adminId: widget.user.id,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Chat room deleted successfully'),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _ChatRoomListItem extends StatelessWidget {
  final ChatRoom chatRoom;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  const _ChatRoomListItem({
    required this.chatRoom,
    required this.onArchive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(child: Text(chatRoom.name[0].toUpperCase())),
        title: Text(chatRoom.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${chatRoom.participants.length} participants'),
            Text('Type: ${chatRoom.departmentId}'),
            if (chatRoom.isArchived == true) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'ARCHIVED',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.orange[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'archive',
              child: Row(
                children: [
                  Icon(
                    chatRoom.isArchived == true
                        ? Icons.unarchive
                        : Icons.archive,
                    color: chatRoom.isArchived == true
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Text(chatRoom.isArchived == true ? 'Unarchive' : 'Archive'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  const Icon(Icons.delete, color: Colors.red),
                  const SizedBox(width: 8),
                  const Text('Delete'),
                ],
              ),
            ),
          ],
          onSelected: (value) {
            if (value == 'archive') {
              onArchive();
            } else if (value == 'delete') {
              onDelete();
            }
          },
        ),
      ),
    );
  }
}
