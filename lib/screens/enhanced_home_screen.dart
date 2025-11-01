import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'chat_list_screen.dart';
import 'activity_feed_screen.dart';

import 'enhanced_profile_screen.dart';
import '../screens/contact_screen.dart';

import '../widgets/enterprise_search_delegate.dart';
import '../services/chat_service.dart';
import '../screens/chat_screen.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import '../screens/advanced_search_screen.dart';
import '../services/admin_service.dart';
import '../services/connectivity_service.dart';
import '../utils/offline_queue_manager.dart';

class EnhancedHomeScreen extends StatefulWidget {
  final UserModel user;
  final SharedPreferences prefs;
  final VoidCallback onLogout;
  final ChatRoom? chatRoom;
  final AdminService? adminService;
  final ConnectivityService? connectivityService;
  final OfflineQueueManager? offlineQueueManager;

  // Navigation callbacks from App.dart
  final VoidCallback? onNavigateToAdminDashboard;
  final VoidCallback? onNavigateToAnalytics;
  final VoidCallback? onNavigateToChatManagement;
  final VoidCallback? onNavigateToReportManagement;
  final VoidCallback? onNavigateToAdvancedSearch;

  const EnhancedHomeScreen({
    super.key,
    required this.user,
    required this.prefs,
    required this.onLogout,
    this.chatRoom,
    this.adminService,
    this.connectivityService,
    this.offlineQueueManager,
    this.onNavigateToAdminDashboard,
    this.onNavigateToAnalytics,
    this.onNavigateToChatManagement,
    this.onNavigateToReportManagement,
    this.onNavigateToAdvancedSearch,
  });

  @override
  State<EnhancedHomeScreen> createState() => _EnhancedHomeScreenState();
}

class _EnhancedHomeScreenState extends State<EnhancedHomeScreen>
    with AutomaticKeepAliveClientMixin {
  int _currentIndex = 0;
  final ChatService _chatService = ChatService();
  final List<Widget> _screens = [];
  bool _showAdminScreens = false;
  bool _isAdminInitialized = false;

  // ✅ FIX: Add PageStorage keys for each screen
  final List<GlobalKey> _pageKeys = [
    GlobalKey(),
    GlobalKey(),
    GlobalKey(),
    GlobalKey(),
  ];
  final PageStorageBucket _pageStorageBucket = PageStorageBucket();
  @override
  bool get wantKeepAlive => true;

  VoidCallback? get _startVideoCall => null;

  @override
  void initState() {
    super.initState();

    print(
      '🚀 EnhancedHomeScreen INIT - User: ${widget.user.name}, Admin: ${widget.user.isAdmin}',
    );
    print('🔑 Widget Key: ${widget.key}');
    _checkAdminStatus();
    _initializeAdminServices();
    _initializeScreens();
  }

  @override
  void didUpdateWidget(EnhancedHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    print(
      '🔄 EnhancedHomeScreen UPDATED - User: ${widget.user.name}, Admin: ${widget.user.isAdmin}',
    );

    // 🔥 CRITICAL: Re-check admin status if user or isAdmin flag changed
    if (oldWidget.user.isAdmin != widget.user.isAdmin) {
      _checkAdminStatus();
      if (widget.user.isAdmin) {
        _initializeAdminServices();
      }
    }
  }

  void _initializeAdminServices() async {
    if (widget.user.isAdmin && widget.adminService != null) {
      try {
        await widget.adminService!.initializeForUser(widget.user.id);
        if (mounted) {
          setState(() {
            _isAdminInitialized = true;
          });
        }
      } catch (e) {
        print('Admin service initialization failed: $e');
      }
    }
  }

  void _checkAdminStatus() {
    // Always use the LATEST widget.user.isAdmin
    final shouldShowAdmin = widget.user.isAdmin;
    if (_showAdminScreens != shouldShowAdmin) {
      setState(() {
        _showAdminScreens = shouldShowAdmin;
      });
    }
  }

  void _initializeScreens() {
    // ✅ FIX: Initialize screens with proper PageStorage

    _screens.addAll([
      PageStorage(
        key: _pageKeys[0],
        bucket: _pageStorageBucket,
        child: ChatListScreen(user: widget.user, prefs: widget.prefs),
      ),
      PageStorage(
        key: _pageKeys[1],
        bucket: _pageStorageBucket,
        child: ActivityFeedScreen(
          currentUser: widget.user,
          prefs: widget.prefs,
          onLogout: widget.onLogout,
        ),
      ),

      PageStorage(
        key: _pageKeys[3],
        bucket: _pageStorageBucket,
        child: EnhancedProfileScreen(
          user: widget.user,
          onLogout: widget.onLogout,
        ),
      ),
    ]);
  }

  List<BottomNavigationBarItem> _getNavigationItems() {
    final baseItems = [
      const BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
      const BottomNavigationBarItem(
        icon: Icon(Icons.dashboard),
        label: 'Activity',
      ),
      const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
      const BottomNavigationBarItem(
        icon: Icon(Icons.video_call),
        label: 'Calls',
      ),
    ];

    if (_showAdminScreens && _isAdminInitialized) {
      return [
        ...baseItems,
        const BottomNavigationBarItem(
          icon: Icon(Icons.admin_panel_settings),
          label: 'Admin',
        ),
      ];
    }

    return baseItems;
  }

  void _onIndexChanged(int index) {
    if (_showAdminScreens && _isAdminInitialized && index == 4) {
      _navigateToAdminDashboard();
    } else {
      if (index >= 0 && index < _screens.length) {
        setState(() {
          _currentIndex = index;
        });
      }
    }
  }

  void _navigateToAdminDashboard() {
    if (widget.onNavigateToAdminDashboard != null) {
      widget.onNavigateToAdminDashboard!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => UnifiedAdminDashboard(
            user: widget.user,
            adminService: widget.adminService!,
            connectivityService: widget.connectivityService,
            offlineQueueManager: widget.offlineQueueManager,
          ),
        ),
      );
    }
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Row(
        children: [
          const Text('Enterprise Connect Pro'),
          if (widget.user.isAdmin) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.admin_panel_settings,
                    size: 12,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'ADMIN',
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
        ],
      ),
      backgroundColor: Colors.blue[700],
      foregroundColor: Colors.white,
      elevation: 0,
      actions: [
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: _showAdvancedSearch,
        ),
        IconButton(
          icon: const Icon(Icons.video_call),
          onPressed: _startVideoCall,
        ),
        if (widget.user.isAdmin && _isAdminInitialized) _buildAdminQuickMenu(),
      ],
    );
  }

  Widget _buildAdminQuickMenu() {
    return PopupMenuButton<String>(
      onSelected: (value) => _handleAdminQuickAction(value),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'admin_dashboard',
          child: Row(
            children: [
              Icon(Icons.dashboard, size: 20),
              SizedBox(width: 8),
              Text('Admin Dashboard'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'advanced_search',
          child: Row(
            children: [
              Icon(Icons.search, size: 20),
              SizedBox(width: 8),
              Text('Advanced Search'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'offline_status',
          child: Row(
            children: [
              Icon(
                Icons.cloud_off,
                size: 20,
                color: widget.connectivityService?.isConnected == false
                    ? Colors.orange
                    : Colors.green,
              ),
              const SizedBox(width: 8),
              Text(
                widget.connectivityService?.isConnected == false
                    ? 'Offline Mode'
                    : 'Online',
              ),
            ],
          ),
        ),
      ],
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.admin_panel_settings,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
  }

  void _handleAdminQuickAction(String action) {
    switch (action) {
      case 'admin_dashboard':
        _navigateToAdminDashboard();
        break;
      case 'advanced_search':
        _showAdvancedSearchDialog();
        break;
      case 'offline_status':
        _showConnectivityStatus();
        break;
    }
  }

  void _showAdvancedSearchDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdvancedSearchScreen(userId: widget.user.id),
        maintainState: true,
      ),
    );
  }

  void _showConnectivityStatus() {
    final isConnected = widget.connectivityService?.isConnected ?? true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isConnected ? Icons.cloud_done : Icons.cloud_off,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(
              isConnected
                  ? 'You are online'
                  : 'You are offline - messages will be queued',
            ),
          ],
        ),
        backgroundColor: isConnected ? Colors.green : Colors.orange,
      ),
    );
  }

  void _showAdvancedSearch() {
    if (widget.user.isAdmin) {
      _showAdvancedSearchDialog();
    } else {
      _showSearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // ✅ REQUIRED for AutomaticKeepAliveClientMixin

    return Scaffold(
      appBar: _buildAppBar(),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens, // ✅ FIX: Using IndexedStack to preserve state
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onIndexChanged,
        type: BottomNavigationBarType.fixed,
        items: _getNavigationItems(),
        selectedItemColor: Colors.blue[700],
        unselectedItemColor: Colors.grey,
      ),
      floatingActionButton: _buildFloatingActionButton(_currentIndex),
    );
  }

  Widget? _buildFloatingActionButton(int currentIndex) {
    switch (currentIndex) {
      case 0: // Chats
        return FloatingActionButton(
          heroTag: "fab_chats",
          onPressed: _startNewChat,
          child: const Icon(Icons.message),
        );
      case 2: // Calls
        return FloatingActionButton(
          heroTag: "fab_calls",
          onPressed: _startVideoCall,
          child: const Icon(Icons.video_call),
        );
      default:
        return null;
    }
  }

  void _startNewChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ContactsScreen(currentUser: widget.user, forMessage: true),
        maintainState: true,
      ),
    );
  }

  void _showSearch() {
    showSearch(
      context: context,
      delegate: EnterpriseSearchDelegate(
        chatService: _chatService,
        currentUser: widget.user,
        chatRoomId: widget.chatRoom?.id,
        onChatSelected: (chatRoom) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                chatRoom: chatRoom,
                currentUser: widget.user,
                chatRoomId: chatRoom.id,
                currentUserId: widget.user.id,
                prefs: widget.prefs,
                onLogout: () {},
              ),
            ),
          );
        },
        onMessageSelected: (Message message) {
          // Create a proper UserModel with ALL required fields
          final otherUser = UserModel(
            id: message.senderId,
            name: message.senderName ?? 'Unknown User',
            email: '',
            imageUrl: null,
            profileImage: null,
            department: 'General',
            position: 'Employee',
            isOnline: true,
            lastSeen: DateTime.now(),
            status: 'Available',
            phone: '',
            location: '',
            skills: [],
            preferences: {},
            language: 'en',
            teams: [],
            role: 'user',
            isSuspended: false,
            permissions: [],
            createdAt: DateTime.now(),
            lastActive: DateTime.now(),
            adminPreferences: {},
            isAdmin: false, // ← REQUIRED
            isActive: true, // ← REQUIRED
          );

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                currentUser: widget.user,
                chatRoomId: null,
                currentUserId: widget.user.id,
                otherUser: otherUser,
                prefs: widget.prefs,
                onLogout: widget
                    .onLogout, // ← Use widget.onLogout, not empty function
              ),
              maintainState: true,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}

class UnifiedAdminDashboard extends StatefulWidget {
  final UserModel user;
  final AdminService adminService;
  final ConnectivityService? connectivityService;
  final OfflineQueueManager? offlineQueueManager;

  const UnifiedAdminDashboard({
    super.key,
    required this.user,
    required this.adminService,
    this.connectivityService,
    this.offlineQueueManager,
  });

  @override
  State<UnifiedAdminDashboard> createState() => _UnifiedAdminDashboardState();
}

class _UnifiedAdminDashboardState extends State<UnifiedAdminDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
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
        title: const Text('Admin Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
            Tab(icon: Icon(Icons.chat), text: 'Chat Management'),
            Tab(icon: Icon(Icons.report), text: 'Reports'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          AdminOverviewSection(
            user: widget.user,
            adminService: widget.adminService,
            connectivityService: widget.connectivityService,
            offlineQueueManager: widget.offlineQueueManager,
          ),
          AnalyticsSection(
            user: widget.user,
            adminService: widget.adminService,
          ),
          ChatManagementSection(
            user: widget.user,
            adminService: widget.adminService,
          ),
          ReportManagementSection(
            user: widget.user,
            adminService: widget.adminService,
          ),
        ],
      ),
    );
  }
}

class AdminOverviewSection extends StatelessWidget {
  final UserModel user;
  final AdminService adminService;
  final ConnectivityService? connectivityService;
  final OfflineQueueManager? offlineQueueManager;

  const AdminOverviewSection({
    super.key,
    required this.user,
    required this.adminService,
    this.connectivityService,
    this.offlineQueueManager,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Admin Overview',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // System Status Cards
          const Text(
            'System Status',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildStatusCard(
                'Connectivity',
                connectivityService?.isConnected == true ? 'Online' : 'Offline',
                connectivityService?.isConnected == true
                    ? Icons.cloud_done
                    : Icons.cloud_off,
                connectivityService?.isConnected == true
                    ? Colors.green
                    : Colors.orange,
              ),
              _buildStatusCard(
                'Active Users',
                'Loading...',
                Icons.people,
                Colors.blue,
              ),
              _buildStatusCard(
                'Pending Messages',
                offlineQueueManager != null ? '${offlineQueueManager!}' : '0',
                Icons.queue,
                Colors.purple,
              ),
              _buildStatusCard(
                'System Health',
                'Stable',
                Icons.health_and_safety,
                Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Quick Actions
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildActionCard(
                'User Management',
                Icons.people_alt,
                Colors.blue,
                () {
                  // Navigate to user management
                },
              ),
              _buildActionCard(
                'System Settings',
                Icons.settings,
                Colors.grey,
                () {
                  // Navigate to system settings
                },
              ),
              _buildActionCard(
                'Backup & Restore',
                Icons.backup,
                Colors.green,
                () {
                  // Navigate to backup
                },
              ),
              _buildActionCard(
                'Security Logs',
                Icons.security,
                Colors.orange,
                () {
                  // Navigate to security logs
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Recent Activity
          const Text(
            'Recent Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildRecentActivityList(),
        ],
      ),
    );
  }

  Widget _buildStatusCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivityList() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildActivityItem(
              'System backup completed',
              '2 hours ago',
              Icons.backup,
            ),
            _buildActivityItem(
              'New user registered',
              '4 hours ago',
              Icons.person_add,
            ),
            _buildActivityItem(
              'Security scan completed',
              '6 hours ago',
              Icons.security,
            ),
            _buildActivityItem(
              'Database optimized',
              '1 day ago',
              Icons.storage,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(String title, String time, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(title),
      subtitle: Text(time),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}

class AnalyticsSection extends StatelessWidget {
  final UserModel user;
  final AdminService adminService;

  const AnalyticsSection({
    super.key,
    required this.user,
    required this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Analytics Cards
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildAnalyticsCard(
                'Total Users',
                '1,234',
                Icons.people,
                Colors.blue,
              ),
              _buildAnalyticsCard(
                'Active Chats',
                '567',
                Icons.chat,
                Colors.green,
              ),
              _buildAnalyticsCard(
                'Video Calls',
                '89',
                Icons.video_call,
                Colors.purple,
              ),
              _buildAnalyticsCard(
                'Messages Sent',
                '12,345',
                Icons.message,
                Colors.orange,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Charts Section
          const Text(
            'Usage Statistics',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildChartPlaceholder('User Activity Over Time'),
          const SizedBox(height: 16),
          _buildChartPlaceholder('Message Volume by Hour'),

          const SizedBox(height: 24),

          // Performance Metrics
          const Text(
            'Performance Metrics',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildPerformanceMetrics(),
        ],
      ),
    );
  }

  Widget _buildAnalyticsCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartPlaceholder(String title) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  'Chart Visualization\n(Extract from analytics_dashboard.dart)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildMetricItem('Response Time', '125ms', 'Good'),
            _buildMetricItem('Uptime', '99.9%', 'Excellent'),
            _buildMetricItem('Error Rate', '0.2%', 'Good'),
            _buildMetricItem('Load Time', '1.2s', 'Acceptable'),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String metric, String value, String status) {
    Color statusColor = Colors.green;
    if (status == 'Acceptable') statusColor = Colors.orange;
    if (status == 'Poor') statusColor = Colors.red;

    return ListTile(
      title: Text(metric),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              style: TextStyle(color: statusColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatManagementSection extends StatelessWidget {
  final UserModel user;
  final AdminService adminService;

  const ChatManagementSection({
    super.key,
    required this.user,
    required this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chat Management',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Management Actions
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildManagementAction(
                'Monitor Chats',
                Icons.monitor,
                Colors.blue,
              ),
              _buildManagementAction(
                'Archive Chats',
                Icons.archive,
                Colors.orange,
              ),
              _buildManagementAction('Export Data', Icons.notes, Colors.green),
              _buildManagementAction(
                'Clear History',
                Icons.cleaning_services,
                Colors.red,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Active Chats
          const Text(
            'Active Chat Rooms',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildActiveChatsList(),

          const SizedBox(height: 24),

          // Chat Statistics
          const Text(
            'Chat Statistics',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildChatStatistics(),
        ],
      ),
    );
  }

  Widget _buildManagementAction(String title, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () {},
        child: Container(
          width: 120,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveChatsList() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildChatRoomItem('General Support', '45 participants', 'Active'),
            _buildChatRoomItem('Technical Team', '12 participants', 'Active'),
            _buildChatRoomItem('Sales Department', '23 participants', 'Active'),
            _buildChatRoomItem('Project Alpha', '8 participants', 'Idle'),
          ],
        ),
      ),
    );
  }

  Widget _buildChatRoomItem(String name, String participants, String status) {
    Color statusColor = status == 'Active' ? Colors.green : Colors.orange;

    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: Colors.blue,
        child: Icon(Icons.chat, color: Colors.white),
      ),
      title: Text(name),
      subtitle: Text(participants),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(status, style: TextStyle(color: statusColor, fontSize: 12)),
      ),
      onTap: () {
        // Navigate to chat room management
      },
    );
  }

  Widget _buildChatStatistics() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildStatItem('Total Chat Rooms', '156'),
            _buildStatItem('Active Now', '23'),
            _buildStatItem('Messages Today', '1,234'),
            _buildStatItem('Avg. Response Time', '2.3 min'),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class ReportManagementSection extends StatelessWidget {
  final UserModel user;
  final AdminService adminService;

  const ReportManagementSection({
    super.key,
    required this.user,
    required this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Report Management',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Report Summary
          const Text(
            'Report Summary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildReportSummaryCard(
                'Pending',
                '5',
                Icons.pending,
                Colors.orange,
              ),
              _buildReportSummaryCard(
                'In Review',
                '3',
                Icons.reviews,
                Colors.blue,
              ),
              _buildReportSummaryCard(
                'Resolved',
                '12',
                Icons.check_circle,
                Colors.green,
              ),
              _buildReportSummaryCard(
                'Total',
                '20',
                Icons.summarize,
                Colors.purple,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Recent Reports
          const Text(
            'Recent Reports',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildRecentReportsList(),

          const SizedBox(height: 24),

          // Report Actions
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _buildReportActions(),
        ],
      ),
    );
  }

  Widget _buildReportSummaryCard(
    String status,
    String count,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              status,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              count,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentReportsList() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildReportItem('Inappropriate Content', 'Pending', Colors.orange),
            _buildReportItem('Spam Messages', 'In Review', Colors.blue),
            _buildReportItem('User Harassment', 'Resolved', Colors.green),
            _buildReportItem('System Issue', 'Pending', Colors.orange),
          ],
        ),
      ),
    );
  }

  Widget _buildReportItem(String title, String status, Color statusColor) {
    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: Colors.red,
        child: Icon(Icons.report, color: Colors.white),
      ),
      title: Text(title),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(status, style: TextStyle(color: statusColor, fontSize: 12)),
      ),
      onTap: () {},
    );
  }

  Widget _buildReportActions() {
    return Row(
      children: [
        Expanded(
          child: Card(
            elevation: 2,
            child: InkWell(
              onTap: () {},
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(Icons.analytics, size: 40, color: Colors.blue),
                    SizedBox(height: 8),
                    Text(
                      'Generate Report',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Card(
            elevation: 2,
            child: InkWell(
              onTap: () {
                // Export data
              },
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(Icons.import_export, size: 40, color: Colors.green),
                    SizedBox(height: 8),
                    Text(
                      'Export Data',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
