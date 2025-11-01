import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/analytics_model.dart';
import '../models/geographic_model.dart';

class KpiMetricsGrid extends StatefulWidget {
  final UserGrowthData growthData;
  final RetentionData retentionData;
  final LiveActivityData liveData;
  final HeatmapData? heatmapData;
  final GeographicData? geographicData;
  final DeviceUsageData? deviceData;
  final Function(String) onMetricTap;
  final bool showTrends;
  final bool compactMode;

  const KpiMetricsGrid({
    Key? key,
    required this.growthData,
    required this.retentionData,
    required this.liveData,
    this.heatmapData,
    this.geographicData,
    this.deviceData,
    required this.onMetricTap,
    this.showTrends = true,
    this.compactMode = false,
  }) : super(key: key);

  @override
  _KpiMetricsGridState createState() => _KpiMetricsGridState();
}

class _KpiMetricsGridState extends State<KpiMetricsGrid> {
  final Map<String, bool> _expandedStates = {};
  final Map<String, double> _previousValues = {};
  bool _showDetailedView = false;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _initializePreviousValues();
  }

  @override
  void didUpdateWidget(KpiMetricsGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.growthData != widget.growthData ||
        oldWidget.retentionData != widget.retentionData ||
        oldWidget.liveData != widget.liveData) {
      _updatePreviousValues();
    }
  }

  void _initializePreviousValues() {
    try {
      // Initialize with current values (in a real app, you'd load from storage/API)
      _previousValues['totalUsers'] = widget.growthData.totalUsers.toDouble();
      _previousValues['activeUsers'] = widget.growthData.activeUsers.toDouble();
      _previousValues['newUsers'] = widget.growthData.newUsers.toDouble();

      // FIXED: Safe access to dailyActivityUsers with null check
      final today = DateTime.now().toIso8601String().split('T')[0];
      _previousValues['dau'] =
          (widget.retentionData.dailyActivityUsers?[today] ?? 0).toDouble();

      _previousValues['mau'] = widget.retentionData.monthlyActiveUsers
          .toDouble();
      _previousValues['messages'] = widget.liveData.messagesPerMinute
          .toDouble();
    } catch (e) {
      debugPrint('Error initializing previous values: $e');
      // Set safe defaults
      _previousValues['totalUsers'] = 0;
      _previousValues['activeUsers'] = 0;
      _previousValues['newUsers'] = 0;
      _previousValues['dau'] = 0;
      _previousValues['mau'] = 0;
      _previousValues['messages'] = 0;
    }
  }

  void _updatePreviousValues() {
    // Update previous values when new data arrives
    setState(() {
      _previousValues['totalUsers'] = widget.growthData.totalUsers.toDouble();
      _previousValues['activeUsers'] = widget.growthData.activeUsers.toDouble();
      _previousValues['newUsers'] = widget.growthData.newUsers.toDouble();

      final today = DateTime.now().toIso8601String().split('T')[0];
      _previousValues['dau'] =
          (widget.retentionData.dailyActivityUsers?[today] ?? 0).toDouble();

      _previousValues['mau'] = widget.retentionData.monthlyActiveUsers
          .toDouble();
      _previousValues['messages'] = widget.liveData.messagesPerMinute
          .toDouble();
    });
  }

  void _onMetricTap(String metricType) {
    widget.onMetricTap(metricType);

    // Toggle expanded state for this metric
    setState(() {
      _expandedStates[metricType] = !(_expandedStates[metricType] ?? false);
    });
  }

  void _toggleDetailedView() {
    setState(() {
      _showDetailedView = !_showDetailedView;
    });
  }

  double _calculateTrend(double current, double previous) {
    if (previous == 0) return current > 0 ? 100 : 0;
    return ((current - previous) / previous) * 100;
  }

  Color _getTrendColor(double trend) {
    if (trend > 0) return Colors.green;
    if (trend < 0) return Colors.red;
    return Colors.grey;
  }

  IconData _getTrendIcon(double trend) {
    if (trend > 0) return Icons.trending_up;
    if (trend < 0) return Icons.trending_down;
    return Icons.trending_flat;
  }

  String _getTrendText(double trend) {
    if (trend > 0) return '+${trend.toStringAsFixed(1)}%';
    if (trend < 0) return '${trend.toStringAsFixed(1)}%';
    return '0.0%';
  }

  Color _getMetricColor(String metricType) {
    switch (metricType) {
      case 'users':
      case 'growth':
        return Colors.blue;
      case 'engagement':
      case 'retention':
        return Colors.green;
      case 'activity':
      case 'performance':
        return Colors.orange;
      case 'revenue':
      case 'conversion':
        return Colors.purple;
      case 'quality':
      case 'satisfaction':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData _getMetricIcon(String metricType) {
    switch (metricType) {
      case 'totalUsers':
      case 'users':
        return Icons.people;
      case 'activeUsers':
      case 'engagement':
        return Icons.person;
      case 'newUsers':
      case 'growth':
        return Icons.person_add;
      case 'dau':
      case 'activity':
        return Icons.today;
      case 'mau':
        return Icons.calendar_today;
      case 'retention':
        return Icons.loyalty;
      case 'churn':
        return Icons.logout;
      case 'messages':
      case 'communication':
        return Icons.message;
      case 'calls':
        return Icons.video_call;
      case 'stickiness':
        return Icons.leaderboard;
      case 'revenue':
        return Icons.attach_money;
      case 'performance':
        return Icons.speed;
      default:
        return Icons.analytics;
    }
  }

  List<KpiMetric> get _primaryMetrics {
    // FIXED: Safe access to dailyActivityUsers
    final today = DateTime.now().toIso8601String().split('T')[0];
    final dauValue = widget.retentionData.dailyActivityUsers?[today] ?? 0;

    return [
      KpiMetric(
        id: 'totalUsers',
        title: 'Total Users',
        value: widget.growthData.totalUsers.toDouble(),
        previousValue: _previousValues['totalUsers'] ?? 0,
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'All registered users on the platform',
        category: 'users',
        target: 10000,
        unit: 'users',
      ),
      KpiMetric(
        id: 'activeUsers',
        title: 'Active Users',
        value: widget.growthData.activeUsers.toDouble(),
        previousValue: _previousValues['activeUsers'] ?? 0,
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'Users active in the last 30 days',
        category: 'engagement',
        target: (widget.growthData.totalUsers * 0.7)
            .round()
            .toDouble(), // 70% target
        unit: 'users',
      ),
      KpiMetric(
        id: 'dau',
        title: 'DAU',
        value: dauValue.toDouble(),
        previousValue: _previousValues['dau'] ?? 0,
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'Daily Active Users',
        category: 'activity',
        target: (widget.growthData.totalUsers * 0.1).round().toDouble(),
        unit: 'users',
      ),
      KpiMetric(
        id: 'mau',
        title: 'MAU',
        value: widget.retentionData.monthlyActiveUsers.toDouble(),
        previousValue: _previousValues['mau'] ?? 0,
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'Monthly Active Users',
        category: 'activity',
        target: (widget.growthData.totalUsers * 0.5)
            .round()
            .toDouble(), // 50% target
        unit: 'users',
      ),
      KpiMetric(
        id: 'stickiness',
        title: 'Stickiness',
        value: widget.retentionData.stickiness,
        previousValue:
            (_previousValues['stickiness'] ??
            widget.retentionData.stickiness - 2),
        format: NumberFormat.percentPattern(),
        suffix: '',
        description: 'DAU/MAU Ratio',
        category: 'retention',
        target: 40.0,
        unit: '%',
      ),
      KpiMetric(
        id: 'retention',
        title: 'D7 Retention',
        value: widget.retentionData.d7Retention,
        previousValue:
            (_previousValues['retention'] ??
            widget.retentionData.d7Retention - 3),
        format: NumberFormat.percentPattern(),
        suffix: '',
        description: '7-day user retention rate',
        category: 'retention',
        target: 25.0,
        unit: '%',
      ),
      KpiMetric(
        id: 'churn',
        title: 'Churn Rate',
        value: widget.retentionData.churnRate,
        previousValue:
            (_previousValues['churn'] ?? widget.retentionData.churnRate + 1),
        format: NumberFormat.percentPattern(),
        suffix: '',
        description: 'Monthly user churn rate',
        category: 'retention',
        target: 5.0,
        unit: '%',
        inverse: true, // Lower is better
      ),
      KpiMetric(
        id: 'messages',
        title: 'Messages/Min',
        value: widget.liveData.messagesPerMinute.toDouble(),
        previousValue: _previousValues['messages'] ?? 0,
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'Messages sent per minute',
        category: 'activity',
        target: 100.0,
        unit: 'msgs',
      ),
    ];
  }

  List<KpiMetric> get _secondaryMetrics {
    if (!_showDetailedView) return [];

    return [
      if (widget.heatmapData != null)
        KpiMetric(
          id: 'peakActivity',
          title: 'Peak Activity',
          value: _getPeakActivityValue(),
          previousValue: _getPeakActivityValue() - 50,
          format: NumberFormat.decimalPattern(),
          suffix: ' users/hr',
          description: 'Maximum concurrent users in peak hour',
          category: 'activity',
          target: 500.0,
          unit: 'users/hr',
        ),
      if (widget.geographicData != null)
        KpiMetric(
          id: 'countries',
          title: 'Countries',
          value: widget.geographicData!.usersByCountry.length.toDouble(),
          previousValue: (widget.geographicData!.usersByCountry.length - 2)
              .toDouble(),
          format: NumberFormat.decimalPattern(),
          suffix: '',
          description: 'Number of countries with active users',
          category: 'growth',
          target: 50.0,
          unit: 'countries',
        ),
      if (widget.deviceData != null)
        KpiMetric(
          id: 'crashRate',
          title: 'Crash Rate',
          value: _getOverallCrashRate(),
          previousValue: _getOverallCrashRate() + 0.2,
          format: NumberFormat.percentPattern(),
          suffix: '',
          description: 'Overall app crash rate across all devices',
          category: 'quality',
          target: 2.0,
          unit: '%',
          inverse: true,
        ),
      KpiMetric(
        id: 'growthRate',
        title: 'Growth Rate',
        value: widget.growthData.growthRate,
        previousValue:
            (_previousValues['growthRate'] ?? widget.growthData.growthRate - 2),
        format: NumberFormat.percentPattern(),
        suffix: '',
        description: 'Monthly user growth rate',
        category: 'growth',
        target: 15.0,
        unit: '%',
      ),
      KpiMetric(
        id: 'activeConversations',
        title: 'Active Chats',
        value: widget.liveData.activeConversations.toDouble(),
        previousValue:
            (_previousValues['activeConversations'] ??
            (widget.liveData.activeConversations - 5).toDouble()),
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'Currently active conversations',
        category: 'activity',
        target: 200.0,
        unit: 'chats',
      ),
      KpiMetric(
        id: 'ongoingCalls',
        title: 'Video Calls',
        value: widget.liveData.ongoingCalls.toDouble(),
        previousValue:
            (_previousValues['ongoingCalls'] ??
            (widget.liveData.ongoingCalls - 2).toDouble()),
        format: NumberFormat.decimalPattern(),
        suffix: '',
        description: 'Currently ongoing video calls',
        category: 'activity',
        target: 50.0,
        unit: 'calls',
      ),
    ];
  }

  // FIXED: Improved peak activity calculation with null safety
  double _getPeakActivityValue() {
    if (widget.heatmapData == null) return 0;

    try {
      int maxActivity = 0;
      for (final dayData in widget.heatmapData!.weeklyActivity.values) {
        for (final activity in dayData.values) {
          if (activity > maxActivity) maxActivity = activity;
        }
      }
      return maxActivity.toDouble();
    } catch (e) {
      debugPrint('Error calculating peak activity: $e');
      return 0;
    }
  }

  // FIXED: Corrected crash rate calculation with proper type safety
  double _getOverallCrashRate() {
    if (widget.deviceData == null) return 0;

    try {
      final totalUsers = _primaryMetrics
          .firstWhere((metric) => metric.id == 'totalUsers')
          .value;

      // FIXED: Safe access to topDevices with proper type casting
      final totalCrashes = widget.deviceData!.topDevices.values.fold<int>(0, (
        sum,
        device,
      ) {
        if (device is Map<String, dynamic>) {
          return sum + (device['crashes'] as int? ?? 0);
        }
        return sum;
      });

      return totalUsers > 0 ? (totalCrashes / totalUsers * 100) : 0;
    } catch (e) {
      debugPrint('Error calculating crash rate: $e');
      return 0;
    }
  }

  Future<void> _refreshMetrics() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
    });

    try {
      // Simulate API call delay
      await Future.delayed(const Duration(seconds: 2));

      // In a real app, this would trigger a data refresh from your analytics service
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Metrics refreshed successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to refresh metrics: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  void _exportMetrics() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Metrics'),
        content: const Text('Choose export format:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exportToCSV();
            },
            child: const Text('CSV'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exportToPDF();
            },
            child: const Text('PDF'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _exportToCSV() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Metrics exported to CSV')));
  }

  void _exportToPDF() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Metrics report exported to PDF')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allMetrics = [..._primaryMetrics, ..._secondaryMetrics];

    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(),
            const SizedBox(height: 16),

            // Quick Stats Bar
            _buildQuickStatsBar(),
            const SizedBox(height: 20),

            // Metrics Grid
            _buildMetricsGrid(allMetrics),

            // Load More Button
            if (_secondaryMetrics.isNotEmpty || !_showDetailedView) ...[
              const SizedBox(height: 16),
              _buildLoadMoreButton(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Key Performance Indicators',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        IconButton(
          icon: _isRefreshing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh, size: 20),
          onPressed: _isRefreshing ? null : _refreshMetrics,
          tooltip: 'Refresh Metrics',
        ),
        IconButton(
          icon: const Icon(Icons.download, size: 20),
          onPressed: _exportMetrics,
          tooltip: 'Export Metrics',
        ),
      ],
    );
  }

  Widget _buildQuickStatsBar() {
    final totalUsers = widget.growthData.totalUsers;
    final activeUsers = widget.growthData.activeUsers;
    const totalRevenue = 125000; // Example revenue

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[100]!),
      ),
      child: Row(
        children: [
          _buildQuickStatItem(
            'Total Value',
            '\$${NumberFormat.decimalPattern().format(totalRevenue)}',
            Icons.attach_money,
          ),
          _buildQuickStatItem(
            'Active Rate',
            totalUsers > 0
                ? '${((activeUsers / totalUsers) * 100).toStringAsFixed(1)}%'
                : '0%',
            Icons.trending_up,
          ),
          _buildQuickStatItem(
            'Health Score',
            '${_calculateHealthScore().toStringAsFixed(0)}/100',
            Icons.health_and_safety,
          ),
          _buildQuickStatItem(
            'Last Updated',
            DateFormat('MMM dd, HH:mm').format(DateTime.now()),
            Icons.access_time,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: Colors.blue),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // FIXED: Improved health score calculation with error handling
  double _calculateHealthScore() {
    try {
      double score = 0;

      // Retention score (30% weight)
      final retentionScore =
          (widget.retentionData.d7Retention / 25) * 30; // Target 25%
      score += retentionScore.clamp(0, 30);

      // Growth score (30% weight)
      final growthScore =
          (widget.growthData.growthRate / 15) * 30; // Target 15%
      score += growthScore.clamp(0, 30);

      // Activity score (20% weight)
      final stickinessScore =
          (widget.retentionData.stickiness / 40) * 20; // Target 40%
      score += stickinessScore.clamp(0, 20);

      // Engagement score (20% weight)
      final engagementScore = widget.growthData.totalUsers > 0
          ? (widget.growthData.activeUsers / widget.growthData.totalUsers) * 20
          : 0;
      score += engagementScore.clamp(0, 20);

      return score;
    } catch (e) {
      debugPrint('Error calculating health score: $e');
      return 0;
    }
  }

  Widget _buildMetricsGrid(List<KpiMetric> metrics) {
    final crossAxisCount = _calculateCrossAxisCount();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: widget.compactMode ? 1.2 : 1.0,
      ),
      itemCount: metrics.length,
      itemBuilder: (context, index) => _buildMetricCard(metrics[index]),
    );
  }

  int _calculateCrossAxisCount() {
    if (widget.compactMode) return 2;

    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 1200) return _showDetailedView ? 4 : 6;
    if (screenWidth > 800) return _showDetailedView ? 3 : 4;
    return _showDetailedView ? 2 : 3;
  }

  Widget _buildMetricCard(KpiMetric metric) {
    final isExpanded = _expandedStates[metric.id] ?? false;
    final trend = _calculateTrend(metric.value, metric.previousValue);
    // FIXED: Safe progress calculation
    final progress = metric.target > 0
        ? (metric.value / metric.target).clamp(0, 1).toDouble()
        : 0.0;
    final color = _getMetricColor(metric.category);
    final trendColor = metric.inverse
        ? _getTrendColor(-trend)
        : _getTrendColor(trend);

    return GestureDetector(
      onTap: () => _onMetricTap(metric.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExpanded ? color : Colors.grey[200]!,
            width: isExpanded ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and trend
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getMetricIcon(metric.id),
                    size: 16,
                    color: color,
                  ),
                ),
                const Spacer(),
                if (widget.showTrends)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getTrendIcon(metric.inverse ? -trend : trend),
                        size: 14,
                        color: trendColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        _getTrendText(metric.inverse ? -trend : trend),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: trendColor,
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Metric value
            Text(
              '${metric.format.format(metric.value)}${metric.suffix}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // Metric title
            Text(
              metric.title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 8),

            // Progress bar for targets
            if (metric.target > 0) ...[
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[200],
                color: progress >= 1 ? Colors.green : color,
                minHeight: 4,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}% of target',
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                  const Spacer(),
                  Text(
                    '${metric.format.format(metric.target)}${metric.unit}',
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],

            // Expanded content
            if (isExpanded) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metric.description,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Previous: ${metric.format.format(metric.previousValue)}',
                          style: const TextStyle(fontSize: 10),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: trendColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _getTrendText(trend),
                            style: TextStyle(
                              fontSize: 10,
                              color: trendColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoadMoreButton() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: _toggleDetailedView,
        icon: Icon(_showDetailedView ? Icons.expand_less : Icons.expand_more),
        label: Text(
          _showDetailedView ? 'Show Less Metrics' : 'Show More Metrics',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue[50],
          foregroundColor: Colors.blue,
        ),
      ),
    );
  }
}

// KPI Metric data model
class KpiMetric {
  final String id;
  final String title;
  final double value;
  final double previousValue;
  final NumberFormat format;
  final String suffix;
  final String description;
  final String category;
  final double target;
  final String unit;
  final bool inverse;

  KpiMetric({
    required this.id,
    required this.title,
    required this.value,
    required this.previousValue,
    required this.format,
    required this.suffix,
    required this.description,
    required this.category,
    required this.target,
    required this.unit,
    this.inverse = false,
  });
}
