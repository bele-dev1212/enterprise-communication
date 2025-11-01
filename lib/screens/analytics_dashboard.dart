import 'package:enterprise_communication_pro/models/analytics_dashboard_model.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import '../models/analytics_model.dart';
import '../services/analytics_service.dart';
import '../models/user_model.dart';
import '../widgets/analytics/user_growth_chart.dart' as growth;
import '../widgets/analytics/active_hours_heatmap.dart';
import '../widgets/analytics/retention_chart.dart';
import '../widgets/analytics/geographic_map.dart';
import '../widgets/analytics/device_usage_chart.dart';
import '../widgets/analytics/kpi_metrics_grid.dart';
import '../widgets/analytics/live_activity_stream.dart';
import '../widgets/analytics/analytics_date_picker.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  final UserModel currentUser;

  const AnalyticsDashboardScreen({super.key, required this.currentUser});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();
  DateTime _selectedDate = DateTime.now();
  ChartType _selectedChart = ChartType.messages;
  AnalyticsType _selectedAnalyticsType = AnalyticsType.user;
  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  AnalyticsDashboardData? _dashboardData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await _analyticsService.getDashboardData(_dateRange);
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading dashboard data: $e')),
        );
      }
    }
  }

  void _onDateRangeChanged(DateTimeRange newRange) {
    setState(() {
      _dateRange = newRange;
    });
    _loadDashboardData();
  }

  void _onAnalyticsTypeChanged(AnalyticsType type) {
    setState(() {
      _selectedAnalyticsType = type;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            onPressed: _selectDate,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _dashboardData == null
          ? const Center(child: Text('No data available'))
          : SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // Analytics Type Selector
                  _buildAnalyticsTypeSelector(),

                  // Date Range Picker
                  AnalyticsDatePicker(
                    initialRange: _dateRange,
                    onRangeChanged: _onDateRangeChanged,
                    showQuickOptions: true,
                  ),

                  // Analytics Content
                  _buildAnalyticsContent(),
                ],
              ),
            ),
    );
  }

  Widget _buildAnalyticsTypeSelector() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Wrap(
        spacing: 8.0,
        children: AnalyticsType.values.map((type) {
          return ChoiceChip(
            label: Text(_getAnalyticsTypeLabel(type)),
            selected: _selectedAnalyticsType == type,
            onSelected: (selected) {
              _onAnalyticsTypeChanged(type);
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAnalyticsContent() {
    switch (_selectedAnalyticsType) {
      case AnalyticsType.user:
        return _buildUserAnalytics();
      case AnalyticsType.team:
        return _buildTeamAnalytics();
      case AnalyticsType.performance:
        return _buildPerformanceAnalytics();
      case AnalyticsType.overview:
        return _buildOverviewAnalytics();
    }
  }

  Widget _buildUserAnalytics() {
    return Column(
      children: [
        // KPI Metrics Grid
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
          onMetricTap: (metric) {
            // Handle metric tap
          },
        ),
        const SizedBox(height: 16),

        // Chart Type Selector for individual user analytics
        _buildChartSelector(),
        const SizedBox(height: 16),

        // Date Selector for individual user analytics
        _buildDateSelector(),
        const SizedBox(height: 16),

        // Individual User Analytics Charts
        SizedBox(
          height: 300,
          child: StreamBuilder<UserAnalytics>(
            stream: _analyticsService.getUserAnalyticsStream(
              widget.currentUser.id,
              _selectedDate,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final analytics =
                  snapshot.data ??
                  UserAnalytics(
                    userId: widget.currentUser.id,
                    date: _selectedDate,
                  );

              return _buildChart(analytics);
            },
          ),
        ),
        const SizedBox(height: 16),

        // User Growth Chart
        growth.UserGrowthChart(
          growthData: _dashboardData!.userGrowth,
          dateRange: _dateRange,
          onDateRangeChanged: _onDateRangeChanged,
          showAnnotations: true,
        ),
        const SizedBox(height: 16),

        // Retention Chart
        RetentionChart(
          retentionData: _dashboardData!.retentionData,
          dateRange: _dateRange,
          onCohortSelected: (cohort) {
            // Handle cohort selection
          },
          showPredictions: true,
        ),
        const SizedBox(height: 16),

        // Performance Metrics
        _buildPerformanceMetrics(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTeamAnalytics() {
    return Column(
      children: [
        // Team KPI Metrics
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
          onMetricTap: (metric) {
            // Handle metric tap
          },
        ),
        const SizedBox(height: 16),

        // Active Hours Heatmap
        ActiveHoursHeatmap(
          heatmapData: _dashboardData!.heatMapData,
          dateRange: _dateRange,
          onCellTap: (day, hour) {
            // Handle heatmap cell tap
          },
          showIntensityScale: true,
        ),
        const SizedBox(height: 16),

        // Geographic Distribution
        GeographicMap(
          geographicData: _dashboardData!.geographicData,
          dateRange: _dateRange,
          onRegionSelected: (country, region) {
            // Handle region selection
          },
          showHeatmap: true,
        ),
        const SizedBox(height: 16),

        // Team Engagement Metrics
        _buildTeamEngagementChart(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPerformanceAnalytics() {
    return Column(
      children: [
        // Device Usage Chart
        DeviceUsageChart(
          deviceData: _dashboardData!.deviceData,
          dateRange: _dateRange,
          onDeviceSelected: (platform, device) {
            // Handle device selection
          },
          showPerformance: true,
          showCrashAnalysis: true,
        ),
        const SizedBox(height: 16),

        // Performance Metrics Grid
        _buildDetailedPerformanceMetrics(),
        const SizedBox(height: 16),

        // System Performance Charts
        _buildSystemPerformanceCharts(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildOverviewAnalytics() {
    return Column(
      children: [
        // Comprehensive KPI Metrics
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
          onMetricTap: (metric) {
            // Handle metric tap
          },
          showTrends: true,
          compactMode: false,
        ),
        const SizedBox(height: 16),

        // Live Activity Stream
        LiveActivityStream(
          recentActivities: _dashboardData!.recentActivities,
          onActivitySelected: (activity) {
            // Handle activity tap
          },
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
            engagementRate: 0,
          ),
          onUserSelected: (String userId) {
            print('User selected: $userId');
          },
        ),
        const SizedBox(height: 16),

        // User Growth Overview
        growth.UserGrowthChart(
          growthData: _dashboardData!.userGrowth,
          dateRange: _dateRange,
          onDateRangeChanged: _onDateRangeChanged,
          chartType: growth.ChartType.area,
        ),
        const SizedBox(height: 16),

        // Retention Overview
        RetentionChart(
          retentionData: _dashboardData!.retentionData,
          dateRange: _dateRange,
          onCohortSelected: (cohort) {
            // Handle cohort selection
          },
          showBenchmarks: true,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildChartSelector() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Wrap(
        spacing: 8.0,
        children: ChartType.values.map((type) {
          return ChoiceChip(
            label: Text(_getChartTypeLabel(type)),
            selected: _selectedChart == type,
            onSelected: (selected) {
              setState(() {
                _selectedChart = type;
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          const Text('Date:'),
          const SizedBox(width: 8),
          TextButton(
            onPressed: _selectDate,
            child: Text(
              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(UserAnalytics analytics) {
    switch (_selectedChart) {
      case ChartType.messages:
        return _buildMessagesChart(analytics);
      case ChartType.calls:
        return _buildCallsChart(analytics);
      case ChartType.files:
        return _buildFilesChart(analytics);
      case ChartType.engagement:
        return _buildEngagementChart(analytics);
      case ChartType.area:
        return _buildAreaChart(analytics);
    }
  }

  Widget _buildAreaChart(UserAnalytics analytics) {
    return SfCartesianChart(
      primaryXAxis: CategoryAxis(),
      primaryYAxis: NumericAxis(),
      series: <AreaSeries<ChartData, String>>[
        AreaSeries<ChartData, String>(
          dataSource: _getAreaChartData(analytics),
          xValueMapper: (ChartData data, _) => data.x,
          yValueMapper: (ChartData data, _) => data.y,
          color: Colors.blue.withOpacity(0.3),
          borderColor: Colors.blue,
          borderWidth: 2,
        ),
      ],
      tooltipBehavior: TooltipBehavior(enable: true),
    );
  }

  List<ChartData> _getAreaChartData(UserAnalytics analytics) {
    // Return your area chart data based on analytics
    final monthlyData = analytics.monthlyActivity;
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return List<ChartData>.generate(
      monthlyData.length,
      (index) => ChartData(
        months[index % months.length],
        monthlyData[index].toDouble(),
      ),
    );
  }

  Widget _buildMessagesChart(UserAnalytics analytics) {
    final maxValue = (analytics.messagesSent + analytics.messagesReceived + 5)
        .toDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxValue,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final labels = ['Sent', 'Received'];
                return value.toInt() < labels.length
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(labels[value.toInt()]),
                      )
                    : const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(value.toInt().toString());
              },
            ),
          ),
        ),
        gridData: FlGridData(show: true),
        borderData: FlBorderData(show: false),
        barGroups: [
          BarChartGroupData(
            x: 0,
            barRods: [
              BarChartRodData(
                toY: analytics.messagesSent.toDouble(),
                color: Colors.blue,
                width: 20,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          ),
          BarChartGroupData(
            x: 1,
            barRods: [
              BarChartRodData(
                toY: analytics.messagesReceived.toDouble(),
                color: Colors.green,
                width: 20,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCallsChart(UserAnalytics analytics) {
    final totalCalls = analytics.callsMade + analytics.callsReceived;
    if (totalCalls == 0) {
      return const Center(child: Text('No call data available'));
    }

    return PieChart(
      PieChartData(
        sections: [
          PieChartSectionData(
            value: analytics.callsMade.toDouble(),
            color: Colors.orange,
            title: '${analytics.callsMade}',
            radius: 60,
            titleStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          PieChartSectionData(
            value: analytics.callsReceived.toDouble(),
            color: Colors.purple,
            title: '${analytics.callsReceived}',
            radius: 60,
            titleStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        startDegreeOffset: 180,
      ),
    );
  }

  Widget _buildFilesChart(UserAnalytics analytics) {
    return LineChart(
      LineChartData(
        lineTouchData: LineTouchData(enabled: false),
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return const Text('Files Shared');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(value.toInt().toString());
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: 1,
        minY: 0,
        maxY: analytics.filesShared.toDouble() + 5,
        lineBarsData: [
          LineChartBarData(
            spots: [
              const FlSpot(0, 0),
              FlSpot(1, analytics.filesShared.toDouble()),
            ],
            isCurved: true,
            color: Colors.red,
            barWidth: 4,
            isStrokeCapRound: true,
            belowBarData: BarAreaData(show: false),
            dotData: FlDotData(show: true),
          ),
        ],
      ),
    );
  }

  Widget _buildEngagementChart(UserAnalytics analytics) {
    final data = [
      _ChartData('Messages', analytics.messagesSent, Colors.blue),
      _ChartData('Calls', analytics.callsMade, Colors.orange),
      _ChartData('Files', analytics.filesShared, Colors.green),
      _ChartData('Announcements', analytics.announcementsRead, Colors.purple),
      _ChartData('Polls', analytics.pollsParticipated, Colors.red),
    ];

    final maxValue =
        data.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble() + 5;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxValue,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return value.toInt() < data.length
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(data[value.toInt()].label),
                      )
                    : const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(value.toInt().toString());
              },
            ),
          ),
        ),
        gridData: FlGridData(show: true),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: item.value.toDouble(),
                color: item.color,
                width: 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTeamEngagementChart() {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Team Engagement Overview',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: Text(
                    'Team engagement data visualization\nfor period: ${_dateRange.start.day}/${_dateRange.start.month} - ${_dateRange.end.day}/${_dateRange.end.month}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailedPerformanceMetrics() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detailed Performance Metrics',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            _buildMetricRow('App Start Time', '1.2s'),
            _buildMetricRow('Message Send Time', '0.3s'),
            _buildMetricRow('File Upload Speed', '2.1 MB/s'),
            _buildMetricRow('Call Connection Time', '0.8s'),
            _buildMetricRow('Server Response Time', '120ms'),
            _buildMetricRow('Database Query Time', '45ms'),
            _buildMetricRow('Memory Usage', '256MB'),
            _buildMetricRow('CPU Usage', '23%'),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemPerformanceCharts() {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'System Performance Overview',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: Text(
                    'System performance charts visualization\nfor period: ${_dateRange.start.day}/${_dateRange.start.month} - ${_dateRange.end.day}/${_dateRange.end.month}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Performance Metrics',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            _buildMetricRow('App Start Time', '1.2s'),
            _buildMetricRow('Message Send Time', '0.3s'),
            _buildMetricRow('File Upload Speed', '2.1 MB/s'),
            _buildMetricRow('Call Connection Time', '0.8s'),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  String _getChartTypeLabel(ChartType type) {
    switch (type) {
      case ChartType.messages:
        return 'Messages';
      case ChartType.calls:
        return 'Calls';
      case ChartType.files:
        return 'Files';
      case ChartType.engagement:
        return 'Engagement';
      case ChartType.area:
        return 'Area';
    }
  }

  String _getAnalyticsTypeLabel(AnalyticsType type) {
    switch (type) {
      case AnalyticsType.user:
        return 'User Analytics';
      case AnalyticsType.team:
        return 'Team Analytics';
      case AnalyticsType.performance:
        return 'Performance';
      case AnalyticsType.overview:
        return 'Overview';
    }
  }

  @override
  void dispose() {
    // Cancel all timers, controllers, subscriptions FIRST
    // _timer?.cancel();
    // _animationController?.dispose();
    // _streamSubscription?.cancel();

    // Then call super.dispose()
    super.dispose();
  }
}

class _ChartData {
  final String label;
  final int value;
  final Color color;

  _ChartData(this.label, this.value, this.color);
}

enum ChartType { messages, calls, files, engagement, area }

enum AnalyticsType { user, team, performance, overview }

class ChartData {
  final String x;
  final double y;

  ChartData(this.x, this.y);
}
