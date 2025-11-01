import 'package:enterprise_communication_pro/models/analytics_dashboard_model.dart';
import 'package:enterprise_communication_pro/models/analytics_model.dart';
import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../services/analytics_service.dart';
import '../models/user_model.dart';
import '../widgets/analytics/user_growth_chart.dart';
import '../widgets/analytics/active_hours_heatmap.dart';
import '../widgets/analytics/retention_chart.dart' hide ChartType;
import '../widgets/analytics/geographic_map.dart';
import '../widgets/analytics/device_usage_chart.dart' as device_usage_chart;
import '../widgets/analytics/kpi_metrics_grid.dart';
import '../widgets/analytics/live_activity_stream.dart';
import '../widgets/analytics/analytics_date_picker.dart';
import '../widgets/analytics/export_controls.dart';

class AnalyticsScreen extends StatefulWidget {
  final UserModel currentUser;

  const AnalyticsScreen({super.key, required this.currentUser});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  final AdminService _adminService = AdminService();
  final AnalyticsService _analyticsService = AnalyticsService();
  late TabController _tabController;

  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );

  AnalyticsDashboardData? _dashboardData;
  bool _isLoading = true;
  bool _showAdminLogs = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await _analyticsService.getDashboardData(_dateRange);
      setState(() {
        _dashboardData = data as AnalyticsDashboardData?;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackbar('Failed to load analytics data: $e');
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _onDateRangeChanged(DateTimeRange newRange) {
    setState(() {
      _dateRange = newRange;
    });
    _loadDashboardData();
  }

  void _toggleAdminLogs() {
    setState(() {
      _showAdminLogs = !_showAdminLogs;
    });
  }

  void _exportAnalytics() {
    if (_dashboardData == null) return;

    final exportData = ExportData(
      title: 'Analytics Dashboard - ${DateTime.now().toString()}',
      headers: _getExportHeaders(),
      rows: _getExportRows(),
      metadata: {
        'exported_at': DateTime.now().toIso8601String(),
        'date_range': _dateRange,
        'admin_id': widget.currentUser.id,
      },
    );

    showDialog(
      context: context,
      builder: (context) => ExportControls(
        data: exportData,
        title: 'Analytics Dashboard',
        onExportCompleted: (result) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Exported ${result.fileName} successfully'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  List<String> _getExportHeaders() {
    return ['Metric', 'Value', 'Previous', 'Change %', 'Category'];
  }

  List<List<dynamic>> _getExportRows() {
    if (_dashboardData == null) return [];

    return [
      [
        'Total Users',
        _dashboardData!.userGrowth.totalUsers,
        '0',
        '+100%',
        'Growth',
      ],
      [
        'Active Users',
        _dashboardData!.userGrowth.activeUsers,
        '0',
        '+100%',
        'Engagement',
      ],
      [
        'Retention Rate',
        '${_dashboardData!.retentionData.d7Retention.toStringAsFixed(1)}%',
        '0%',
        '+100%',
        'Retention',
      ],
      [
        'Messages Today',
        (_dashboardData!.liveData?.messagesPerMinute ?? 0) * 60,
        '0',
        '+100%',
        'Activity',
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardData,
            tooltip: 'Refresh Data',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _exportAnalytics,
            tooltip: 'Export Analytics',
          ),
          IconButton(
            icon: Icon(
              _showAdminLogs ? Icons.analytics : Icons.admin_panel_settings,
            ),
            onPressed: _toggleAdminLogs,
            tooltip: _showAdminLogs ? 'Show Analytics' : 'Show Admin Logs',
          ),
        ],
        bottom: _showAdminLogs
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Users'),
                  Tab(text: 'Engagement'),
                  Tab(text: 'Performance'),
                ],
              ),
      ),
      body: _showAdminLogs ? _buildAdminLogs() : _buildAnalyticsDashboard(),
    );
  }

  Widget _buildAnalyticsDashboard() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_dashboardData == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Failed to load analytics data',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadDashboardData,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverOverlapAbsorber(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildUsersTab(),
          _buildEngagementTab(),
          _buildPerformanceTab(),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return Builder(
      builder: (context) {
        return CustomScrollView(
          slivers: [
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            ),
            SliverList(
              delegate: SliverChildListDelegate([
                // Date Range Picker
                AnalyticsDatePicker(
                  initialRange: _dateRange,
                  onRangeChanged: _onDateRangeChanged,
                  showQuickOptions: true,
                  showCompareOption: true,
                ),
                const SizedBox(height: 16),

                // KPI Grid
                KpiMetricsGrid(
                  growthData: _dashboardData!.userGrowth,
                  retentionData: _dashboardData!.retentionData,
                  liveData:
                      _dashboardData!.liveData ??
                      LiveActivityData(
                        usersOnline: 0,
                        activeConversations: 0,
                        ongoingCalls: 0,
                        messagesPerMinute: 0,
                        currentUsers: 0,
                        activeCalls: 0,
                        activeSessions: 0,
                        engagementRate: 0.0,
                      ),
                  onMetricTap: (metric) => _showMetricDetails(metric),
                  showTrends: true,
                ),

                const SizedBox(height: 16),

                // Live Activity Stream
                LiveActivityStream(
                  recentActivities: _dashboardData!.recentActivities,
                  onActivitySelected: (activity) =>
                      _showActivityDetails(activity),
                  showUserAvatars: true,
                  autoRefresh: true,
                  liveData: LiveActivityData(
                    usersOnline: 0,
                    activeConversations: 0,
                    ongoingCalls: 0,
                    messagesPerMinute: 0,
                    currentUsers: 0,
                    activeCalls: 0,
                    activeSessions: 0,
                    engagementRate: 0.0,
                  ),
                  onUserSelected: (String p1) {},
                ),

                const SizedBox(height: 16),

                // User Growth Chart
                SizedBox(
                  height: 400,
                  child: UserGrowthChart(
                    growthData: _dashboardData!.userGrowth,
                    dateRange: _dateRange,
                    onDateRangeChanged: _onDateRangeChanged,
                    showAnnotations: true,
                    chartType: ChartType.line,
                  ),
                ),

                const SizedBox(height: 16),

                // Retention Chart
                SizedBox(
                  height: 400,
                  child: RetentionChart(
                    retentionData: _dashboardData!.retentionData,
                    dateRange: _dateRange,
                    onCohortSelected: (cohort) => _showCohortDetails(cohort),
                    showPredictions: true,
                    showBenchmarks: true,
                  ),
                ),

                const SizedBox(height: 16),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUsersTab() {
    return Builder(
      builder: (context) {
        return CustomScrollView(
          slivers: [
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            ),
            SliverList(
              delegate: SliverChildListDelegate([
                // User Growth Chart
                SizedBox(
                  height: 400,
                  child: UserGrowthChart(
                    growthData: _dashboardData!.userGrowth,
                    dateRange: _dateRange,
                    onDateRangeChanged: _onDateRangeChanged,
                    chartType: ChartType.area,
                  ),
                ),

                const SizedBox(height: 16),

                // Geographic Map
                SizedBox(
                  height: 400,
                  child: GeographicMap(
                    geographicData: _dashboardData!.geographicData,
                    dateRange: _dateRange,
                    onRegionSelected: (country, region) {
                      _showRegionDetails(country, region);
                    },
                    showHeatmap: true,
                    interactive: true,
                  ),
                ),

                const SizedBox(height: 16),

                // Device Usage Chart
                SizedBox(
                  height: 400,
                  child: device_usage_chart.DeviceUsageChart(
                    deviceData: _dashboardData!.deviceData,
                    dateRange: _dateRange,
                    onDeviceSelected: (platform, device) {
                      _showDeviceDetails(platform, device);
                    },
                    showPerformance: true,
                    showTrends: true,
                    showCrashAnalysis: true,
                  ),
                ),

                const SizedBox(height: 16),

                // User Segments
                _buildUserSegments(),

                const SizedBox(height: 16),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEngagementTab() {
    return Builder(
      builder: (context) {
        return CustomScrollView(
          slivers: [
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            ),
            SliverList(
              delegate: SliverChildListDelegate([
                // Retention Chart
                SizedBox(
                  height: 400,
                  child: RetentionChart(
                    retentionData: _dashboardData!.retentionData,
                    dateRange: _dateRange,
                    onCohortSelected: (cohort) {
                      _showCohortDetails(cohort);
                    },
                    showBenchmarks: true,
                  ),
                ),

                const SizedBox(height: 16),

                // Active Hours Heatmap
                SizedBox(
                  height: 400,
                  child: ActiveHoursHeatmap(
                    heatmapData: _dashboardData!.heatMapData,
                    dateRange: _dateRange,
                    onCellTap: (day, hour) {
                      _showTimeSlotDetails(day, hour);
                    },
                    showIntensityScale: true,
                  ),
                ),

                const SizedBox(height: 16),

                // Engagement Metrics
                _buildEngagementMetrics(),

                const SizedBox(height: 16),

                // Feature Usage
                _buildFeatureUsage(),

                const SizedBox(height: 16),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPerformanceTab() {
    return Builder(
      builder: (context) {
        return CustomScrollView(
          slivers: [
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
            ),
            SliverList(
              delegate: SliverChildListDelegate([
                // Device Usage Chart
                SizedBox(
                  height: 400,
                  child: device_usage_chart.DeviceUsageChart(
                    deviceData: _dashboardData!.deviceData,
                    dateRange: _dateRange,
                    onDeviceSelected: (platform, device) {
                      _showDeviceDetails(platform, device);
                    },
                    showPerformance: true,
                    showCrashAnalysis: true,
                  ),
                ),

                const SizedBox(height: 16),

                // System Performance Card
                _buildSystemPerformance(),

                const SizedBox(height: 16),

                // Network Performance Card
                _buildNetworkPerformance(),

                const SizedBox(height: 16),

                // Performance Recommendations Card
                _buildPerformanceRecommendations(),

                const SizedBox(height: 16),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdminLogs() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _adminService.getActivityLogs(limit: 50),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final logs = snapshot.data ?? [];

        if (logs.isEmpty) {
          return const Center(child: Text('No admin activity logs found'));
        }

        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(8),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: Icon(
                  _getActionIcon(log['action']),
                  color: _getActionColor(log['action']),
                ),
                title: Text(
                  log['description'] ?? 'No description',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${log['action']} • ${_formatTime(log['timestamp'])}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (log['targetUser'] != null)
                      Text(
                        'Target: ${log['targetUser']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    if (log['details'] != null)
                      Text(
                        'Details: ${log['details']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _getAdminName(log['adminId']),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getSeverityColor(log['severity']),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _getSeverityText(log['severity']),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                onTap: () => _showLogDetails(log),
              ),
            );
          },
        );
      },
    );
  }

  // Helper methods for admin logs
  IconData _getActionIcon(String action) {
    switch (action) {
      case 'user_suspended':
        return Icons.block;
      case 'user_deleted':
        return Icons.delete_forever;
      case 'user_created':
        return Icons.person_add;
      case 'user_updated':
        return Icons.edit;
      case 'message_deleted':
        return Icons.delete_forever;
      case 'chatroom_deleted':
        return Icons.chat_bubble_outline;
      case 'chatroom_archived':
        return Icons.archive;
      case 'announcement_published':
        return Icons.announcement;
      case 'poll_created':
        return Icons.poll;
      case 'system_maintenance':
        return Icons.build;
      case 'settings_updated':
        return Icons.settings;
      default:
        return Icons.info;
    }
  }

  Color _getActionColor(String action) {
    switch (action) {
      case 'user_suspended':
        return Colors.orange;
      case 'user_deleted':
        return Colors.red;
      case 'message_deleted':
        return Colors.red;
      case 'chatroom_deleted':
        return Colors.red;
      case 'chatroom_archived':
        return Colors.orange;
      case 'user_created':
        return Colors.green;
      case 'announcement_published':
        return Colors.blue;
      case 'poll_created':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getSeverityText(String severity) {
    switch (severity) {
      case 'high':
        return 'HIGH';
      case 'medium':
        return 'MED';
      case 'low':
        return 'LOW';
      default:
        return 'INFO';
    }
  }

  String _getAdminName(String adminId) {
    // In a real app, you would fetch this from your users collection
    return adminId == widget.currentUser.id ? 'You' : 'Admin';
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';

    DateTime time;
    if (timestamp is DateTime) {
      time = timestamp;
    } else if (timestamp is String) {
      time = DateTime.parse(timestamp);
    } else if (timestamp is int) {
      time = DateTime.fromMillisecondsSinceEpoch(timestamp);
    } else {
      return 'Invalid time';
    }

    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }

  // Additional UI components for analytics
  Widget _buildUserSegments() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'User Segments',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSegmentItem(
              'New Users',
              '1,234',
              Colors.green,
              Icons.person_add,
            ),
            _buildSegmentItem(
              'Active Users',
              '8,456',
              Colors.blue,
              Icons.person,
            ),
            _buildSegmentItem(
              'Returning Users',
              '6,789',
              Colors.orange,
              Icons.refresh,
            ),
            _buildSegmentItem(
              'Inactive Users',
              '2,345',
              Colors.red,
              Icons.person_off,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentItem(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label),
      trailing: Text(
        value,
        style: TextStyle(fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildEngagementMetrics() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Engagement Metrics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildMetricItem('Daily Active Users', '12,345', Icons.people),
            _buildMetricItem(
              'Weekly Active Users',
              '45,678',
              Icons.people_outline,
            ),
            _buildMetricItem(
              'Monthly Active Users',
              '89,012',
              Icons.supervised_user_circle,
            ),
            _buildMetricItem('Session Duration', '12.5 min', Icons.timer),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildFeatureUsage() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Feature Usage',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildFeatureUsageItem('messaging', 85.5),
            _buildFeatureUsageItem('voice_calls', 67.2),
            _buildFeatureUsageItem('video_calls', 45.8),
            _buildFeatureUsageItem('file_sharing', 32.1),
            _buildFeatureUsageItem('announcements', 28.7),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureUsageItem(String feature, double usage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(_formatFeatureName(feature))),
          SizedBox(
            width: 100,
            child: LinearProgressIndicator(
              value: usage / 100,
              backgroundColor: Colors.grey[200],
              color: usage > 70
                  ? Colors.green
                  : usage > 40
                  ? Colors.orange
                  : Colors.red,
            ),
          ),
          const SizedBox(width: 8),
          Text('${usage.toStringAsFixed(1)}%'),
        ],
      ),
    );
  }

  String _formatFeatureName(String feature) {
    return feature
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  Widget _buildSystemPerformance() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'System Performance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPerformanceItem(
              'App Start Time',
              '1.2s',
              Icons.rocket_launch,
            ),
            _buildPerformanceItem('Message Send Time', '0.3s', Icons.send),
            _buildPerformanceItem(
              'File Upload Speed',
              '2.1 MB/s',
              Icons.upload,
            ),
            _buildPerformanceItem('Call Connection Time', '0.8s', Icons.call),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkPerformance() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Network Performance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPerformanceItem('Server Response Time', '120ms', Icons.dns),
            _buildPerformanceItem('API Latency', '45ms', Icons.api),
            _buildPerformanceItem('Database Query Time', '23ms', Icons.storage),
            _buildPerformanceItem('Cache Hit Rate', '92%', Icons.memory),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceItem(String label, String value, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Colors.purple),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildPerformanceRecommendations() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Performance Recommendations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildRecommendationItem(
              'Optimize Image Loading',
              'Consider implementing lazy loading for images to improve performance',
              Icons.image,
            ),
            _buildRecommendationItem(
              'Database Indexing',
              'Add indexes to frequently queried fields to improve response times',
              Icons.storage,
            ),
            _buildRecommendationItem(
              'CDN Implementation',
              'Use a CDN for static assets to reduce server load',
              Icons.cloud,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationItem(
    String title,
    String description,
    IconData icon,
  ) {
    return ListTile(
      leading: Icon(icon, color: Colors.orange),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(description),
      trailing: IconButton(
        icon: const Icon(Icons.arrow_forward),
        onPressed: () {
          // Implement recommendation action
        },
      ),
    );
  }

  // Detail dialog methods
  void _showMetricDetails(String metric) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Metric Details: $metric'),
        content: Text('Detailed information about $metric metric.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showActivityDetails(ActivityEvent activity) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activity Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('User: ${activity.userName}'),
            Text('Action: ${activity.type.toString().split('.').last}'),
            Text('Time: ${_formatTime(activity.timestamp)}'),
            if (activity.additionalInfo != null)
              Text('Details: ${activity.additionalInfo}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showUserDetails(String userId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('User Details'),
        content: Text('Details for user: $userId'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showCohortDetails(String cohort) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cohort Details: $cohort'),
        content: const Text('Detailed cohort analysis and retention metrics.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showRegionDetails(String country, String region) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Region: $region, $country'),
        content: Text(
          'User distribution and engagement metrics for $region, $country.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showDeviceDetails(String platform, String device) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Device: $device'),
        content: Text(
          'Performance and usage metrics for $device on $platform.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTimeSlotDetails(String day, String hour) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Time Slot: $day at $hour:00'),
        content: const Text(
          'Activity patterns and user engagement for this time slot.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showLogDetails(Map<String, dynamic> log) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Log Details: ${log['action']}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Action: ${log['action']}'),
              Text('Description: ${log['description']}'),
              Text('Admin: ${_getAdminName(log['adminId'])}'),
              Text('Time: ${_formatTime(log['timestamp'])}'),
              if (log['targetUser'] != null)
                Text('Target User: ${log['targetUser']}'),
              if (log['details'] != null) Text('Details: ${log['details']}'),
              if (log['severity'] != null) Text('Severity: ${log['severity']}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
