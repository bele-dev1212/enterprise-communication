import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth/multi_auth_screen.dart';
import 'screens/enhanced_home_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/analytics_dashboard.dart';
import 'screens/chat_management_screen.dart';
import 'screens/report_management_screen.dart';
import 'screens/advanced_search_screen.dart';
import 'services/auth_service.dart';
import 'services/analytics_service.dart';
import 'services/notification_service.dart';
import 'services/admin_service.dart';
import 'services/connectivity_service.dart';
import 'utils/offline_queue_manager.dart';
import 'models/user_model.dart';

class App extends StatefulWidget {
  final SharedPreferences prefs;
  const App({super.key, required this.prefs});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final AuthService _authService = AuthService();
  final AnalyticsService _analyticsService = AnalyticsService();
  final NotificationService _notificationService = NotificationService();

  late AdminService _adminService;
  late ConnectivityService _connectivityService;
  late OfflineQueueManager _offlineQueueManager;

  UserModel? _currentUser;
  bool _isLoading = true;
  String? _errorMessage;

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _initializeServices();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  void _initializeServices() {
    _adminService = AdminService();
    _connectivityService = ConnectivityService();
    _offlineQueueManager = OfflineQueueManager(
      widget.prefs,
      _connectivityService,
    );
  }

  Future<void> _initializeApp() async {
    try {
      final user = await _authService.getCurrentUser();
      if (user != null) {
        await _analyticsService.identifyUser(user);
        await _notificationService.initializeUserNotifications(user.id);
        if (user.isAdmin) {
          await _adminService.initializeForUser(user.id);
        }
        _offlineQueueManager.processQueue();
      }

      if (mounted) {
        setState(() {
          _currentUser = user;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      print('❌ App initialization error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to initialize app: $e';
        });
      }
    }
  }

  Future<void> _handleLogin(UserModel user) async {
    try {
      await _analyticsService.identifyUser(user);
      await _notificationService.initializeUserNotifications(user.id);
      if (user.isAdmin) {
        await _adminService.initializeForUser(user.id);
      }
      if (mounted) {
        setState(() => _currentUser = user);
      }
      _offlineQueueManager.processQueue();
    } catch (e) {
      print('❌ Login handling error: $e');
      _showErrorSnackBar(
        'Login completed but some services failed to initialize',
      );
    }
  }

  Future<void> _handleLogout() async {
    try {
      if (_currentUser != null) {
        await _analyticsService.clearUserIdentification();
        await _notificationService.clearUserNotifications(_currentUser!.id);
        if (_currentUser!.isAdmin) {
          await _adminService.cleanup();
        }
        await _offlineQueueManager.clearUserQueue(_currentUser!.id);
      }
      await _authService.signOut();

      if (mounted) {
        setState(() => _currentUser = null);
        _navigatorKey.currentState!.pushNamedAndRemoveUntil(
          '/',
          (route) => false,
        );
      }
    } catch (e) {
      print('❌ Logout error: $e');
      _showErrorSnackBar('Error during logout: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 24),
              const Text(
                'App Initialization Error',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage ?? 'Unknown error occurred',
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _retryInitialization,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: const Text('Retry'),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => setState(() {
                  _errorMessage = null;
                  _isLoading = false;
                }),
                child: const Text('Continue Anyway'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _retryInitialization() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await _initializeApp();
  }

  void _navigateToAdminDashboard() {
    _navigatorKey.currentState?.pushNamed('/admin_dashboard');
  }

  void _navigateToAnalytics() {
    _navigatorKey.currentState?.pushNamed('/analytic_dashboard');
  }

  void _navigateToChatManagement() {
    _navigatorKey.currentState?.pushNamed('/chat_management');
  }

  void _navigateToReportManagement() {
    _navigatorKey.currentState?.pushNamed('/report_management');
  }

  void _navigateToAdvancedSearch() {
    _navigatorKey.currentState?.pushNamed('/advanced_search');
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return MaterialApp(
        home: _buildErrorScreen(),
        debugShowCheckedModeBanner: false,
      );
    }

    if (_isLoading) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  'Initializing Enterprise Connect...',
                  style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                ),
                const SizedBox(height: 10),
                StreamBuilder<bool>(
                  stream: _connectivityService.connectionStream,
                  builder: (context, snapshot) {
                    final isConnected = snapshot.data ?? true;
                    return Text(
                      isConnected ? '🟢 Online' : '🟡 Connecting...',
                      style: TextStyle(
                        fontSize: 14,
                        color: isConnected ? Colors.green : Colors.orange,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        debugShowCheckedModeBanner: false,
      );
    }

    return MaterialApp(
      title: 'Enterprise Communication Pro',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      navigatorKey: _navigatorKey,
      // ✅ ONLY use 'home' — do NOT define '/' in routes
      home: _currentUser == null
          ? MultiAuthScreen(onLogin: _handleLogin)
          : EnhancedHomeScreen(
              user: _currentUser!,
              prefs: widget.prefs,
              onLogout: _handleLogout,
              adminService: _adminService,
              connectivityService: _connectivityService,
              offlineQueueManager: _offlineQueueManager,
              onNavigateToAdminDashboard: _navigateToAdminDashboard,
              onNavigateToAnalytics: _navigateToAnalytics,
              onNavigateToChatManagement: _navigateToChatManagement,
              onNavigateToReportManagement: _navigateToReportManagement,
              onNavigateToAdvancedSearch: _navigateToAdvancedSearch,
            ),
      // ✅ Named routes for admin screens ONLY (no '/')
      routes: {
        '/admin_dashboard': (context) =>
            AdminDashboard(user: _currentUser!, adminService: _adminService),
        '/analytic_dashboard': (context) =>
            AnalyticsDashboardScreen(currentUser: _currentUser!),
        '/chat_management': (context) => ChatManagementScreen(
          user: _currentUser!,
          adminService: _adminService,
        ),
        '/report_management': (context) => ReportManagementScreen(
          user: _currentUser!,
          adminService: _adminService,
        ),
        '/advanced_search': (context) =>
            AdvancedSearchScreen(userId: _currentUser!.id),
      },
      debugShowCheckedModeBanner: false,
      navigatorObservers: [HeroController()],
      builder: (context, child) {
        ErrorWidget.builder = (FlutterErrorDetails details) {
          print('🎯 ERROR WIDGET: ${details.exception}');
          if (details.exception.toString().contains('multiple heroes')) {
            return Material(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'UI Rendering Error',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Hero animation conflict detected. This is being fixed.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        _retryInitialization();
                      },
                      child: const Text('Restart App'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ErrorWidget(details.exception);
        };
        return child!;
      },
    );
  }

  @override
  void dispose() {
    _connectivityService.dispose();
    _offlineQueueManager.dispose();
    super.dispose();
  }
}

class MyApp extends StatelessWidget {
  final SharedPreferences prefs;
  const MyApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return App(prefs: prefs);
  }
}
