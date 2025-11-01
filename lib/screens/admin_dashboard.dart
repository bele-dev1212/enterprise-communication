import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../models/user_model.dart';
import 'user_management_screen.dart';
import 'chat_management_screen.dart';
import 'report_management_screen.dart';
import 'analytics_dashboard.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;
  final AdminService? adminService;

  const AdminDashboard({super.key, required this.user, this.adminService});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late AdminService _adminService;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _adminService = widget.adminService ?? AdminService();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Admin Dashboard'),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: widget.user.roleColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.user.roleIcon, size: 12, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    widget.user.displayRole,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
            Tab(icon: Icon(Icons.chat), text: 'Chat Management'),
            Tab(icon: Icon(Icons.report), text: 'Reports'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Overview Dashboard
          _buildOverviewTab(),

          // Tab 2: Analytics Dashboard - Your complete analytics screen
          AnalyticsDashboardScreen(currentUser: widget.user),

          // Tab 3: Chat Management - Your complete chat management screen
          ChatManagementScreen(user: widget.user, adminService: _adminService),

          // Tab 4: Report Management - Your complete report management screen
          ReportManagementScreen(
            user: widget.user,
            adminService: _adminService,
          ),
        ],
      ),
      // Floating action button for quick admin actions
      floatingActionButton: _buildAdminFAB(),
    );
  }

  Widget _buildAdminFAB() {
    return FloatingActionButton(
      heroTag: "admin_fab",
      onPressed: _showQuickAdminActions,
      backgroundColor: widget.user.roleColor,
      child: Icon(widget.user.roleIcon, color: Colors.white),
    );
  }

  void _showQuickAdminActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.analytics, color: widget.user.roleColor),
              title: const Text('View Analytics'),
              onTap: () {
                Navigator.pop(context);
                _tabController.animateTo(1); // Go to Analytics tab
              },
            ),
            ListTile(
              leading: Icon(Icons.chat, color: widget.user.roleColor),
              title: const Text('Chat Management'),
              onTap: () {
                Navigator.pop(context);
                _tabController.animateTo(2); // Go to Chat Management tab
              },
            ),
            ListTile(
              leading: Icon(Icons.report, color: widget.user.roleColor),
              title: const Text('Report Management'),
              onTap: () {
                Navigator.pop(context);
                _tabController.animateTo(3); // Go to Reports tab
              },
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.people, color: widget.user.roleColor),
              title: const Text('User Management'),
              onTap: () {
                // ❌ REMOVE THIS: Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UserManagementScreen(
                      user: widget.user,
                      adminService: _adminService,
                      currentUser: widget.user,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _adminService.getPlatformStats(),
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
                Text(
                  'Failed to load dashboard: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final stats = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: widget.user.roleColor,
                        child: Icon(
                          widget.user.roleIcon,
                          size: 30,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${widget.user.name}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.user.displayRole} • ${widget.user.department}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Statistics Cards
              const Text(
                'Platform Overview',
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
                  _StatCard(
                    title: 'Total Users',
                    value: stats['totalUsers'].toString(),
                    icon: Icons.people,
                    color: Colors.blue,
                  ),
                  _StatCard(
                    title: 'Chat Rooms',
                    value: stats['totalChatRooms'].toString(),
                    icon: Icons.chat,
                    color: Colors.green,
                  ),
                  _StatCard(
                    title: 'Messages',
                    value: stats['totalMessages'].toString(),
                    icon: Icons.message,
                    color: Colors.orange,
                  ),
                  _StatCard(
                    title: 'Active Today',
                    value: stats['activeToday']?.toString() ?? '0',
                    icon: Icons.online_prediction,
                    color: Colors.purple,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Quick Actions
              const Text(
                'Quick Actions',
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
                  _ActionCard(
                    title: 'View Analytics',
                    icon: Icons.analytics,
                    color: Colors.blue,
                    onTap: () => _tabController.animateTo(1),
                  ),
                  _ActionCard(
                    title: 'Manage Chats',
                    icon: Icons.chat,
                    color: Colors.green,
                    onTap: () => _tabController.animateTo(2),
                  ),
                  _ActionCard(
                    title: 'View Reports',
                    icon: Icons.report_problem,
                    color: Colors.orange,
                    onTap: () => _tabController.animateTo(3),
                  ),
                  _ActionCard(
                    title: 'User Management',
                    icon: Icons.people,
                    color: Colors.purple,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => UserManagementScreen(
                            user: widget.user,
                            adminService: _adminService,
                            currentUser: widget.user,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Recent Activity
              const Text(
                'Recent Admin Activity',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _adminService.getActivityLogs(limit: 10),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Text('Error loading activity: ${snapshot.error}');
                  }

                  if (snapshot.hasData && snapshot.data!.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No recent activity'),
                      ),
                    );
                  }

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
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Colors.grey[400],
                          ),
                        ),
                      );
                    },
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
      case 'chatroom_archived':
        return Icons.archive;
      case 'chatroom_unarchived':
        return Icons.unarchive;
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
      case 'chatroom_archived':
        return Colors.blue;
      case 'chatroom_unarchived':
        return Colors.green;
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

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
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

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
