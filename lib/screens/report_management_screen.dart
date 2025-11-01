import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../models/user_model.dart';

class ReportManagementScreen extends StatefulWidget {
  final UserModel user;
  final AdminService? adminService;

  const ReportManagementScreen({
    super.key,
    required this.user,
    this.adminService,
  });

  @override
  State<ReportManagementScreen> createState() => _ReportManagementScreenState();
}

class _ReportManagementScreenState extends State<ReportManagementScreen> {
  late AdminService _adminService;
  int _currentTab =
      0; // 0: Reported Messages, 1: User Reports, 2: System Reports

  @override
  void initState() {
    super.initState();
    _adminService = widget.adminService ?? AdminService();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Report Management'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
          bottom: TabBar(
            tabs: const [
              Tab(text: 'Messages'),
              Tab(text: 'Users'),
              Tab(text: 'System'),
            ],
            onTap: (index) => setState(() => _currentTab = index),
          ),
        ),
        body: TabBarView(
          children: [
            _buildReportedMessagesTab(),
            _buildUserReportsTab(),
            _buildSystemReportsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportedMessagesTab() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _adminService.getReportedMessages(),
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
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final reports = snapshot.data!;

        if (reports.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 64, color: Colors.green),
                SizedBox(height: 16),
                Text(
                  'No Reported Messages',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'All messages are clean!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final report = reports[index];
            return _ReportMessageItem(
              report: report,
              adminService: _adminService,
              currentUser: widget.user,
            );
          },
        );
      },
    );
  }

  Widget _buildUserReportsTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people, size: 64, color: Colors.blue),
          SizedBox(height: 16),
          Text(
            'User Reports',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'User reporting features coming soon',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemReportsTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _adminService.getPlatformStats(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final stats = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // System Overview
              const Text(
                'System Overview',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _SystemStatCard(
                    title: 'Total Users',
                    value: stats['totalUsers'].toString(),
                    icon: Icons.people,
                    color: Colors.blue,
                  ),
                  _SystemStatCard(
                    title: 'Chat Rooms',
                    value: stats['totalChatRooms'].toString(),
                    icon: Icons.chat,
                    color: Colors.green,
                  ),
                  _SystemStatCard(
                    title: 'Total Messages',
                    value: stats['totalMessages'].toString(),
                    icon: Icons.message,
                    color: Colors.orange,
                  ),
                  _SystemStatCard(
                    title: 'Active Today',
                    value: stats['activeToday']?.toString() ?? '0',
                    icon: Icons.online_prediction,
                    color: Colors.purple,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Recent Admin Activity
              const Text(
                'Recent Admin Actions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _adminService.getActivityLogs(limit: 10),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                    final logs = snapshot.data!;
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: logs.length,
                      itemBuilder: (context, index) {
                        final log = logs[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(
                              _getActionIcon(log['action']),
                              color: _getActionColor(log['action']),
                            ),
                            title: Text(log['description'] ?? 'No description'),
                            subtitle: Text(
                              '${log['action']} • ${_formatTime(log['timestamp'])}',
                            ),
                          ),
                        );
                      },
                    );
                  }
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No recent admin activity'),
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

  IconData _getActionIcon(String action) {
    switch (action) {
      case 'user_suspended':
        return Icons.block;
      case 'user_unsuspended':
        return Icons.check_circle;
      case 'user_deleted':
        return Icons.delete_forever;
      case 'message_deleted':
        return Icons.delete_forever;
      case 'chatroom_deleted':
        return Icons.delete_sweep;
      default:
        return Icons.info;
    }
  }

  Color _getActionColor(String action) {
    switch (action) {
      case 'user_suspended':
        return Colors.orange;
      case 'user_unsuspended':
        return Colors.green;
      case 'user_deleted':
      case 'message_deleted':
      case 'chatroom_deleted':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

class _ReportMessageItem extends StatefulWidget {
  final Map<String, dynamic> report;
  final AdminService adminService;
  final UserModel currentUser;

  const _ReportMessageItem({
    required this.report,
    required this.adminService,
    required this.currentUser,
  });

  @override
  State<_ReportMessageItem> createState() => _ReportMessageItemState();
}

class _ReportMessageItemState extends State<_ReportMessageItem> {
  bool _isProcessing = false;

  Future<void> _deleteMessage() async {
    setState(() => _isProcessing = true);

    try {
      await widget.adminService.deleteMessage(
        chatRoomId: widget.report['chatRoomId'],
        messageId: widget.report['messageId'],
        reason:
            'Deleted by admin due to user report: ${widget.report['reportReason']}',
        adminId: widget.currentUser.id,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete message: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _dismissReport() async {
    // TODO: Implement report dismissal logic
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report dismissed'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _showActionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manage Report'),
        content: const Text('Choose an action for this reported message.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _dismissReport();
            },
            child: const Text('Dismiss Report'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMessage();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete Message'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.report_problem, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Reported by: ${widget.report['reportedBy']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.report['isResolved'] == true
                        ? Colors.green[100]
                        : Colors.orange[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    widget.report['isResolved'] == true
                        ? 'RESOLVED'
                        : 'PENDING',
                    style: TextStyle(
                      fontSize: 10,
                      color: widget.report['isResolved'] == true
                          ? Colors.green[800]
                          : Colors.orange[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Reason: ${widget.report['reportReason']}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text('Message: ${widget.report['messagePreview']}'),
            const SizedBox(height: 8),
            Text(
              'Reported: ${_formatTime(widget.report['reportDate'])}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            _isProcessing
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _showActionDialog,
                          child: const Text('Manage Report'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _deleteMessage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          child: const Text('Delete Message'),
                        ),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

class _SystemStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SystemStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
