import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/analytics_service.dart';
import '../services/notification_service.dart';
import 'chat_list_screen.dart';
import 'activity_feed_screen.dart';
import 'contact_screen.dart';
import 'admin_dashboard.dart';
// ✅ ADD THIS IMPORT

class HomeScreen extends StatefulWidget {
  final UserModel user;
  final SharedPreferences prefs;
  final VoidCallback onLogout;
  final AnalyticsService analyticsService;
  final NotificationService notificationService;

  const HomeScreen({
    super.key,
    required this.user,
    required this.prefs,
    required this.onLogout,
    required this.analyticsService,
    required this.notificationService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  late List<Widget> _screens;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAsync();
    });
  }

  Future<void> _initializeAsync() async {
    setState(() => _isLoading = true);

    await _initializeScreens();
    await _trackScreenView();

    setState(() => _isLoading = false);
  }

  Future<void> _initializeScreens() async {
    _screens = [
      ActivityFeedScreen(
        currentUser: widget.user,
        prefs: widget.prefs,
        onLogout: widget.onLogout,
      ),
      ChatListScreen(user: widget.user, prefs: widget.prefs),
      ContactsScreen(currentUser: widget.user),
      _buildPlaceholderScreen('Teams Screen'),
      _buildProfileScreen(),
    ];
  }

  Future<void> _trackScreenView() async {
    await widget.analyticsService.trackScreenView(
      screenName: _getTabName(_currentIndex),
      userId: widget.user.id,
    );
  }

  Widget _buildProfileScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? _buildLoadingState()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildUserProfileCard(),
                  const SizedBox(height: 20),
                  _buildQuickActions(),
                  const SizedBox(height: 20),

                  // ✅ ADDED: Debug Tools Section
                  _buildDebugToolsSection(),
                  const SizedBox(height: 20),

                  if (_isUserAdmin()) _buildAdminSection(),
                ],
              ),
            ),
    );
  }

  // ✅ ADDED: Debug Tools Section
  Widget _buildDebugToolsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Debug Tools',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.orange,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Use these tools to test Agora video/voice calls',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 12),

        // ✅ ADDED: Agora Test Card
        Card(
          elevation: 3,
          color: Colors.orange.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.orange.withOpacity(0.3), width: 1),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.bug_report, color: Colors.orange),
            ),
            title: const Text(
              'Test Agora (Debug)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            subtitle: const Text(
              'Test video/voice call functionality',
              style: TextStyle(fontSize: 12),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.orange,
            ),
          ),
        ),

        const SizedBox(height: 8),

        // ✅ ADDED: Additional debug option
        Card(
          elevation: 2,
          child: ListTile(
            leading: const Icon(Icons.settings, color: Colors.grey),
            title: const Text('App Configuration'),
            subtitle: const Text('Check app settings and permissions'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showComingSoon('App Configuration'),
          ),
        ),
      ],
    );
  }

  // ✅ ADDED: Method to open Agora test screen

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading profile...'),
        ],
      ),
    );
  }

  Widget _buildUserProfileCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.blue[100],
              child: Text(
                widget.user.name[0].toUpperCase(),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.user.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              widget.user.email,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _isUserAdmin() ? Colors.blue[100] : Colors.green[100],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _isUserAdmin() ? 'ADMIN' : 'USER',
                style: TextStyle(
                  color: _isUserAdmin() ? Colors.blue[800] : Colors.green[800],
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _ActionCard(
              title: 'Settings',
              icon: Icons.settings,
              color: Colors.purple,
              onTap: () => _showComingSoon('Settings'),
            ),
            _ActionCard(
              title: 'Security',
              icon: Icons.security,
              color: Colors.orange,
              onTap: () => _showComingSoon('Security Settings'),
            ),
            _ActionCard(
              title: 'Notifications',
              icon: Icons.notifications,
              color: Colors.green,
              onTap: () => _showComingSoon('Notification Settings'),
            ),
            _ActionCard(
              title: 'Help & Support',
              icon: Icons.help_center,
              color: Colors.red,
              onTap: () => _showComingSoon('Help & Support'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdminSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Admin Tools',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        const SizedBox(height: 12),
        _AdminCard(
          title: 'Admin Dashboard',
          description: 'Manage users, chat rooms, and system settings',
          icon: Icons.admin_panel_settings,
          color: Colors.red,
          onTap: _openAdminDashboard,
        ),
        const SizedBox(height: 12),
        _AdminCard(
          title: 'User Management',
          description: 'View and manage all users in the system',
          icon: Icons.people,
          color: Colors.blue,
          onTap: () => _showComingSoon('User Management'),
        ),
        const SizedBox(height: 12),
        _AdminCard(
          title: 'System Analytics',
          description: 'View platform statistics and usage data',
          icon: Icons.analytics,
          color: Colors.green,
          onTap: () => _showComingSoon('System Analytics'),
        ),
      ],
    );
  }

  Future<void> _openAdminDashboard() async {
    widget.analyticsService.trackEvent(
      eventName: 'admin_dashboard_accessed',
      parameters: {'user_id': widget.user.id, 'user_name': widget.user.name},
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminDashboard(user: widget.user),
      ),
    );
  }

  bool _isUserAdmin() {
    return widget.user.role == 'admin' || widget.user.email.contains('admin');
  }

  Widget _buildPlaceholderScreen(String screenName) {
    return Scaffold(
      appBar: AppBar(title: Text(screenName)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.build, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              '$screenName Coming Soon',
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'This feature is under development',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature - Coming Soon!'),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onTabTapped(int index) async {
    if (_currentIndex != index) {
      setState(() {
        _currentIndex = index;
      });

      widget.analyticsService.trackEvent(
        eventName: 'tab_changed',
        parameters: {
          'from_tab': _getTabName(_currentIndex),
          'to_tab': _getTabName(index),
          'user_id': widget.user.id,
        },
      );

      await _trackScreenView();
    }
  }

  String _getTabName(int index) {
    switch (index) {
      case 0:
        return 'Activity';
      case 1:
        return 'Chats';
      case 2:
        return 'Contacts';
      case 3:
        return 'Teams';
      case 4:
        return 'Profile';
      default:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getTabName(_currentIndex)),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          if (_isUserAdmin() && _currentIndex != 4)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Admin Access',
              onPressed: _openAdminDashboard,
            ),

          if (_currentIndex == 4)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _showLogoutDialog,
            ),
        ],
      ),
      body: _isLoading
          ? _buildGlobalLoadingState()
          : IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Activity',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
          BottomNavigationBarItem(
            icon: Icon(Icons.contacts),
            label: 'Contacts',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'Teams'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildGlobalLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading app...'),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onLogout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}

// Custom Action Card Widget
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
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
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
}

// Custom Admin Card Widget
class _AdminCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AdminCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      color: color.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withOpacity(0.3), width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
