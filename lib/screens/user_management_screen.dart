import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../models/user_model.dart';

class UserManagementScreen extends StatefulWidget {
  final UserModel currentUser;
  final UserModel user;
  final AdminService adminService;
  const UserManagementScreen({
    super.key,
    required this.currentUser,
    required this.adminService,
    required this.user,
  });

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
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
                hintText: 'Search users...',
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

          // Users List
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _adminService.getAllUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final users = snapshot.data!;
                final filteredUsers = users.where((user) {
                  final searchTerm = _searchController.text.toLowerCase();
                  return user.name.toLowerCase().contains(searchTerm) ||
                      user.email.toLowerCase().contains(searchTerm);
                }).toList();

                return ListView.builder(
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    return _UserListItem(
                      user: user,
                      onSuspend: () => _showSuspendDialog(user),
                      onDelete: () => _showDeleteDialog(user),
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

  void _showSuspendDialog(UserModel user) {
    final TextEditingController reasonController = TextEditingController();
    final bool isCurrentlySuspended = user.isSuspended ?? false;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isCurrentlySuspended ? 'Unsuspend User' : 'Suspend User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('User: ${user.name} (${user.email})'),
            if (!isCurrentlySuspended) ...[
              const SizedBox(height: 16),
              const Text('Reason for suspension:'),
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
                await _adminService.toggleUserSuspension(
                  userId: user.id,
                  suspend: !isCurrentlySuspended,
                  reason: reasonController.text,
                  adminId: widget.currentUser.id,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isCurrentlySuspended
                          ? 'User unsuspended successfully'
                          : 'User suspended successfully',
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
              backgroundColor: isCurrentlySuspended
                  ? Colors.green
                  : Colors.orange,
            ),
            child: Text(isCurrentlySuspended ? 'Unsuspend' : 'Suspend'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(UserModel user) {
    final TextEditingController reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('User: ${user.name} (${user.email})'),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone. All user data will be permanently deleted.',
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
                await _adminService.deleteUser(
                  userId: user.id,
                  reason: reasonController.text,
                  adminId: widget.currentUser.id,
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('User deleted successfully')),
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

class _UserListItem extends StatelessWidget {
  final UserModel user;
  final VoidCallback onSuspend;
  final VoidCallback onDelete;

  const _UserListItem({
    required this.user,
    required this.onSuspend,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(child: Text(user.name[0].toUpperCase())),
        title: Text(user.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            if (user.isSuspended == true) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'SUSPENDED',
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
              value: 'suspend',
              child: Row(
                children: [
                  Icon(
                    user.isSuspended == true ? Icons.person : Icons.block,
                    color: user.isSuspended == true
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Text(user.isSuspended == true ? 'Unsuspend' : 'Suspend'),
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
            if (value == 'suspend') {
              onSuspend();
            } else if (value == 'delete') {
              onDelete();
            }
          },
        ),
      ),
    );
  }
}
