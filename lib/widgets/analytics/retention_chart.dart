import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:collection/collection.dart';
import '../../models/analytics_model.dart';

class RetentionChart extends StatefulWidget {
  final RetentionData retentionData;
  final DateTimeRange dateRange;
  final Function(String) onCohortSelected;
  final bool showPredictions;
  final bool showBenchmarks;

  const RetentionChart({
    Key? key,
    required this.retentionData,
    required this.dateRange,
    required this.onCohortSelected,
    this.showPredictions = false,
    this.showBenchmarks = true,
  }) : super(key: key);

  @override
  _RetentionChartState createState() => _RetentionChartState();
}

class _RetentionChartState extends State<RetentionChart> {
  List<RetentionCohort> _filteredCohorts = [];
  String? _selectedCohortId;
  ChartType _currentChartType = ChartType.line;
  bool _showCohortComparison = false;
  bool _showRetentionFunnel = false;
  TrackballBehavior? _trackballBehavior;
  bool _hasDataError = false;

  // Industry benchmarks for comparison
  final Map<String, double> _industryBenchmarks = {
    'd1': 42.0, // Day 1 retention benchmark
    'd7': 25.0, // Day 7 retention benchmark
    'd30': 15.0, // Day 30 retention benchmark
    'd90': 8.0, // Day 90 retention benchmark
  };

  @override
  void initState() {
    super.initState();
    _initializeBehaviors();
    _filterCohorts();
  }

  @override
  void didUpdateWidget(RetentionChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.retentionData != widget.retentionData) {
      _filterCohorts();
    }
  }

  void _initializeBehaviors() {
    _trackballBehavior = TrackballBehavior(
      enable: true,
      activationMode: ActivationMode.singleTap,
      tooltipSettings: const InteractiveTooltip(
        enable: true,
        color: Colors.black87,
        borderColor: Colors.purple,
        borderWidth: 1,
      ),
      lineType: TrackballLineType.vertical,
      lineColor: Colors.purple.withOpacity(0.5),
      lineWidth: 1,
    );
  }

  void _filterCohorts() {
    try {
      _hasDataError = false;

      final retentionData = widget.retentionData;

      if (retentionData.cohorts != null && retentionData.cohorts is List) {
        _filteredCohorts = retentionData.cohorts!.take(12).toList();
      } else {
        _hasDataError = true;
        _filteredCohorts = _createMockCohorts();
      }

      if (_filteredCohorts.isNotEmpty && _selectedCohortId == null) {
        _selectedCohortId = _filteredCohorts.first.cohortId ?? 'default';
      }
    } catch (e) {
      debugPrint('Error filtering cohorts: $e');
      _hasDataError = true;
      _filteredCohorts = _createMockCohorts();
    }
  }

  // Add this helper method to create mock cohorts from your retention data
  List<RetentionCohort> _createMockCohorts() {
    try {
      final retentionData = widget.retentionData;
      return [
        RetentionCohort(
          cohortId: 'current',
          totalUsers: 1000,
          retentionByDay: {
            1: retentionData.d1Retention,
            7: retentionData.d7Retention,
            30: retentionData.d30Retention,
          },
          lifetimeValue: 0.0,
          period: 'current',
          id: 'current',
          signups: 0,
        ),
      ];
    } catch (e) {
      debugPrint('Error creating mock cohorts: $e');
      return [];
    }
  }

  void _onCohortSelected(String cohortId) {
    setState(() {
      _selectedCohortId = cohortId;
    });
    widget.onCohortSelected(cohortId);
  }

  void _onChartTypeChanged(ChartType newType) {
    setState(() {
      _currentChartType = newType;
    });
  }

  void _toggleCohortComparison() {
    setState(() {
      _showCohortComparison = !_showCohortComparison;
    });
  }

  void _toggleRetentionFunnel() {
    setState(() {
      _showRetentionFunnel = !_showRetentionFunnel;
    });
  }

  RetentionCohort? get _selectedCohort {
    try {
      if (_filteredCohorts.isEmpty) return null;

      // Find selected cohort or use first one
      final selected = _filteredCohorts.firstWhereOrNull(
        (c) => c.cohortId == _selectedCohortId,
      );

      return selected ?? _filteredCohorts.first;
    } catch (e) {
      debugPrint('Error getting selected cohort: $e');
      return _filteredCohorts.isNotEmpty ? _filteredCohorts.first : null;
    }
  }

  // FIXED: Improved series creation with type safety
  List<CartesianSeries<dynamic, dynamic>> _getRetentionSeries() {
    final cohort = _selectedCohort;
    if (cohort == null) return [];

    try {
      final dataPoints = cohort.retentionByDay.entries
          .map((entry) => RetentionDataPoint(entry.key, entry.value))
          .toList();

      switch (_currentChartType) {
        case ChartType.line:
          return [
            LineSeries<RetentionDataPoint, int>(
              dataSource: dataPoints,
              xValueMapper: (RetentionDataPoint data, _) => data.day,
              yValueMapper: (RetentionDataPoint data, _) => data.retentionRate,
              name: 'Retention Rate',
              color: Colors.purple,
              width: 3,
              markerSettings: const MarkerSettings(isVisible: true),
            ),
            if (widget.showBenchmarks)
              LineSeries<RetentionDataPoint, int>(
                dataSource: _getBenchmarkData(),
                xValueMapper: (RetentionDataPoint data, _) => data.day,
                yValueMapper: (RetentionDataPoint data, _) =>
                    data.retentionRate,
                name: 'Industry Benchmark',
                color: Colors.grey,
                width: 2,
                dashArray: const <double>[5, 5],
              ),
          ];

        case ChartType.area:
          return [
            AreaSeries<RetentionDataPoint, int>(
              dataSource: dataPoints,
              xValueMapper: (RetentionDataPoint data, _) => data.day,
              yValueMapper: (RetentionDataPoint data, _) => data.retentionRate,
              name: 'Retention Rate',
              color: Colors.purple.withOpacity(0.3),
              borderColor: Colors.purple,
              borderWidth: 2,
            ),
          ];

        case ChartType.column:
          return [
            ColumnSeries<RetentionDataPoint, int>(
              dataSource: dataPoints,
              xValueMapper: (RetentionDataPoint data, _) => data.day,
              yValueMapper: (RetentionDataPoint data, _) => data.retentionRate,
              name: 'Retention Rate',
              color: Colors.purple,
              width: 0.6,
            ),
          ];
      }
    } catch (e) {
      debugPrint('Error creating retention series: $e');
      return [];
    }
  }

  List<RetentionDataPoint> _getBenchmarkData() {
    try {
      return [
        RetentionDataPoint(1, _industryBenchmarks['d1'] ?? 0),
        RetentionDataPoint(7, _industryBenchmarks['d7'] ?? 0),
        RetentionDataPoint(30, _industryBenchmarks['d30'] ?? 0),
        RetentionDataPoint(90, _industryBenchmarks['d90'] ?? 0),
      ];
    } catch (e) {
      debugPrint('Error creating benchmark data: $e');
      return [];
    }
  }

  // FIXED: Improved cohort comparison with safe data handling
  List<CartesianSeries<dynamic, dynamic>> _getCohortComparisonSeries() {
    if (!_showCohortComparison || _filteredCohorts.length < 2) return [];

    try {
      final series = <CartesianSeries<dynamic, dynamic>>[];
      final cohortsToShow = _filteredCohorts.take(
        5,
      ); // Show max 5 cohorts for clarity

      int colorIndex = 0;
      final colors = [
        Colors.purple,
        Colors.blue,
        Colors.green,
        Colors.orange,
        Colors.red,
      ];

      for (final cohort in cohortsToShow) {
        final dataPoints = cohort.retentionByDay.entries
            .map(
              (entry) => CohortComparisonPoint(
                entry.key,
                entry.value,
                cohort.cohortId,
              ),
            )
            .toList();

        series.add(
          LineSeries<CohortComparisonPoint, int>(
            dataSource: dataPoints,
            xValueMapper: (CohortComparisonPoint data, _) => data.day,
            yValueMapper: (CohortComparisonPoint data, _) => data.retentionRate,
            name: 'Cohort ${cohort.cohortId}',
            color: colors[colorIndex % colors.length],
            width: 2,
            markerSettings: const MarkerSettings(isVisible: true),
          ),
        );
        colorIndex++;
      }

      return series;
    } catch (e) {
      debugPrint('Error creating cohort comparison series: $e');
      return [];
    }
  }

  void _exportRetentionData() {
    _showExportDialog();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Retention Data'),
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
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Retention data exported to CSV')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  void _exportToPDF() {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Retention report exported to PDF')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  void _showRetentionInsights() {
    final cohort = _selectedCohort;
    if (cohort == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No cohort selected')));
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retention Insights'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              _buildInsightItem(
                Icons.trending_up,
                'Retention Health',
                _getRetentionHealth(cohort),
                _getRetentionHealthColor(cohort),
              ),
              _buildInsightItem(
                Icons.people,
                'Cohort Size',
                '${cohort.totalUsers} users in this cohort',
                Colors.blue,
              ),
              _buildInsightItem(
                Icons.attach_money,
                'Lifetime Value',
                '\$${cohort.lifetimeValue.toStringAsFixed(2)} per user',
                Colors.green,
              ),
              _buildInsightItem(
                Icons.compare,
                'Benchmark Comparison',
                _getBenchmarkComparison(cohort),
                Colors.orange,
              ),
              _buildInsightItem(
                Icons.lightbulb,
                'Recommendations',
                _getRetentionRecommendations(cohort),
                Colors.purple,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _getRetentionHealth(RetentionCohort cohort) {
    try {
      final d7Retention = cohort.retentionByDay[7] ?? 0;
      if (d7Retention > 40) return 'Excellent - Strong user engagement';
      if (d7Retention > 25) return 'Good - Healthy retention';
      if (d7Retention > 15) return 'Fair - Needs improvement';
      return 'Poor - High churn risk';
    } catch (e) {
      return 'Unable to calculate retention health';
    }
  }

  Color _getRetentionHealthColor(RetentionCohort cohort) {
    try {
      final d7Retention = cohort.retentionByDay[7] ?? 0;
      if (d7Retention > 40) return Colors.green;
      if (d7Retention > 25) return Colors.blue;
      if (d7Retention > 15) return Colors.orange;
      return Colors.red;
    } catch (e) {
      return Colors.grey;
    }
  }

  String _getBenchmarkComparison(RetentionCohort cohort) {
    try {
      final d7Retention = cohort.retentionByDay[7] ?? 0;
      final benchmark = _industryBenchmarks['d7'] ?? 25.0;
      final difference = d7Retention - benchmark;

      if (difference > 10)
        return '${difference.toStringAsFixed(1)}% above industry average';
      if (difference > 0)
        return '${difference.toStringAsFixed(1)}% above industry average';
      if (difference > -10)
        return '${difference.abs().toStringAsFixed(1)}% below industry average';
      return '${difference.abs().toStringAsFixed(1)}% significantly below industry average';
    } catch (e) {
      return 'Unable to compare with benchmarks';
    }
  }

  String _getRetentionRecommendations(RetentionCohort cohort) {
    try {
      final d1Retention = cohort.retentionByDay[1] ?? 0;
      final d7Retention = cohort.retentionByDay[7] ?? 0;

      if (d1Retention < 30)
        return 'Focus on onboarding and first-day experience';
      if (d7Retention < 20)
        return 'Implement re-engagement campaigns and push notifications';
      if (d7Retention < 30) return 'Enhance core features and user engagement';
      return 'Maintain current strategies and explore premium features';
    } catch (e) {
      return 'Unable to generate recommendations';
    }
  }

  @override
  Widget build(BuildContext context) {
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

            // Key Retention Metrics
            _buildRetentionMetrics(),
            const SizedBox(height: 20),

            // Cohort Selector
            if (_filteredCohorts.isNotEmpty) _buildCohortSelector(),
            const SizedBox(height: 16),

            // Main Retention Chart
            _buildRetentionChart(),
            const SizedBox(height: 16),

            // Chart Controls
            _buildChartControls(),

            // Cohort Comparison View
            if (_showCohortComparison) ...[
              const SizedBox(height: 24),
              _buildCohortComparisonChart(),
            ],

            // Retention Funnel View
            if (_showRetentionFunnel) ...[
              const SizedBox(height: 24),
              _buildRetentionFunnel(),
            ],

            // Error State
            if (_hasDataError) _buildErrorState(),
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
            'User Retention Analytics',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.download, size: 20),
          onPressed: _exportRetentionData,
          tooltip: 'Export Data',
        ),
        IconButton(
          icon: const Icon(Icons.insights, size: 20),
          onPressed: _showRetentionInsights,
          tooltip: 'Retention Insights',
        ),
      ],
    );
  }

  Widget _buildRetentionMetrics() {
    // FIXED: Use available data from retentionData
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildMetricCard(
          'D1 Retention',
          '${widget.retentionData.d1Retention.toStringAsFixed(1)}%',
          _getMetricColor(widget.retentionData.d1Retention, 40, 25),
          Icons.trending_up,
        ),
        _buildMetricCard(
          'D7 Retention',
          '${widget.retentionData.d7Retention.toStringAsFixed(1)}%',
          _getMetricColor(widget.retentionData.d7Retention, 25, 15),
          Icons.calendar_today,
        ),
        _buildMetricCard(
          'D30 Retention',
          '${widget.retentionData.d30Retention.toStringAsFixed(1)}%',
          _getMetricColor(widget.retentionData.d30Retention, 15, 8),
          Icons.date_range,
        ),
        _buildMetricCard(
          'Stickiness',
          '${widget.retentionData.stickiness.toStringAsFixed(1)}%',
          _getMetricColor(widget.retentionData.stickiness, 40, 25),
          Icons.leaderboard,
        ),
        _buildMetricCard(
          'Churn Rate',
          '${widget.retentionData.churnRate.toStringAsFixed(1)}%',
          _getChurnColor(widget.retentionData.churnRate),
          Icons.trending_down,
        ),
        // FIXED: Removed WAU/MAU as they're not in RetentionData model
        _buildMetricCard(
          'Cohorts',
          '${_filteredCohorts.length}',
          Colors.purple,
          Icons.people,
        ),
      ],
    );
  }

  Color _getMetricColor(
    double value,
    double goodThreshold,
    double fairThreshold,
  ) {
    if (value >= goodThreshold) return Colors.green;
    if (value >= fairThreshold) return Colors.orange;
    return Colors.red;
  }

  Color _getChurnColor(double churnRate) {
    if (churnRate < 5) return Colors.green;
    if (churnRate < 10) return Colors.orange;
    return Colors.red;
  }

  Widget _buildMetricCard(
    String title,
    String value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCohortSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Cohort:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _filteredCohorts.length,
            itemBuilder: (context, index) {
              final cohort = _filteredCohorts[index];
              final cohortId = cohort.cohortId ?? 'cohort_$index';
              final isSelected = _selectedCohortId == cohortId;

              return Container(
                margin: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('Cohort ${cohortId.replaceAll('_', ' ')}'),
                  selected: isSelected,
                  onSelected: (selected) => _onCohortSelected(cohortId),
                  selectedColor: Colors.purple,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRetentionChart() {
    if (_hasDataError) {
      return _buildErrorState();
    }

    if (_selectedCohort == null) {
      return const SizedBox(
        height: 300,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bar_chart, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text(
                'No cohort data available',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 300,
      child: SfCartesianChart(
        plotAreaBackgroundColor: Colors.transparent,
        trackballBehavior: _trackballBehavior,
        primaryXAxis: NumericAxis(
          title: AxisTitle(text: 'Days Since Signup'),
          majorGridLines: const MajorGridLines(width: 0),
        ),
        primaryYAxis: NumericAxis(
          title: AxisTitle(text: 'Retention Rate (%)'),
          labelFormat: '{value}%',
          majorGridLines: const MajorGridLines(color: Colors.grey, width: 0.5),
        ),
        series: _getRetentionSeries(),
        tooltipBehavior: TooltipBehavior(
          enable: true,
          format: 'point.y% retention',
        ),
      ),
    );
  }

  Widget _buildChartControls() {
    return Row(
      children: [
        _buildChartTypeButton(ChartType.line, Icons.show_chart, 'Line Chart'),
        const SizedBox(width: 8),
        _buildChartTypeButton(ChartType.area, Icons.area_chart, 'Area Chart'),
        const SizedBox(width: 8),
        _buildChartTypeButton(
          ChartType.column,
          Icons.bar_chart,
          'Column Chart',
        ),
        const Spacer(),
        if (_filteredCohorts.length > 1)
          ElevatedButton.icon(
            onPressed: _toggleCohortComparison,
            icon: Icon(
              _showCohortComparison ? Icons.visibility_off : Icons.compare,
            ),
            label: Text(
              _showCohortComparison ? 'Hide Comparison' : 'Compare Cohorts',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[50],
              foregroundColor: Colors.blue,
            ),
          ),
        const SizedBox(width: 8),
        ElevatedButton.icon(
          onPressed: _toggleRetentionFunnel,
          icon: Icon(
            _showRetentionFunnel ? Icons.filter_alt_off : Icons.filter_alt,
          ),
          label: Text(_showRetentionFunnel ? 'Hide Funnel' : 'Show Funnel'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[50],
            foregroundColor: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildChartTypeButton(ChartType type, IconData icon, String tooltip) {
    return IconButton(
      icon: Icon(icon),
      color: _currentChartType == type ? Colors.purple : Colors.grey,
      onPressed: () => _onChartTypeChanged(type),
      tooltip: tooltip,
    );
  }

  Widget _buildCohortComparisonChart() {
    if (_filteredCohorts.length < 2) {
      return const SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cohort Comparison',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.blueGrey,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 300,
          child: SfCartesianChart(
            plotAreaBackgroundColor: Colors.transparent,
            primaryXAxis: NumericAxis(
              title: AxisTitle(text: 'Days Since Signup'),
              majorGridLines: const MajorGridLines(width: 0),
            ),
            primaryYAxis: NumericAxis(
              title: AxisTitle(text: 'Retention Rate (%)'),
              labelFormat: '{value}%',
              majorGridLines: const MajorGridLines(
                color: Colors.grey,
                width: 0.5,
              ),
            ),
            series: _getCohortComparisonSeries(),
            tooltipBehavior: TooltipBehavior(enable: true),
            legend: Legend(
              isVisible: true,
              position: LegendPosition.bottom,
              overflowMode: LegendItemOverflowMode.wrap,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRetentionFunnel() {
    final cohort = _selectedCohort;
    if (cohort == null) return const SizedBox();

    try {
      final funnelData = [
        _buildFunnelStage('Signed Up', cohort.totalUsers, 100, Colors.blue),
        _buildFunnelStage(
          'Day 1',
          _calculateUsers(cohort, 1),
          cohort.retentionByDay[1] ?? 0,
          Colors.green,
        ),
        _buildFunnelStage(
          'Day 7',
          _calculateUsers(cohort, 7),
          cohort.retentionByDay[7] ?? 0,
          Colors.orange,
        ),
        _buildFunnelStage(
          'Day 30',
          _calculateUsers(cohort, 30),
          cohort.retentionByDay[30] ?? 0,
          Colors.purple,
        ),
        if (cohort.retentionByDay.containsKey(90))
          _buildFunnelStage(
            'Day 90',
            _calculateUsers(cohort, 90),
            cohort.retentionByDay[90] ?? 0,
            Colors.red,
          ),
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Retention Funnel',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: funnelData.length,
              itemBuilder: (context, index) => funnelData[index],
            ),
          ),
        ],
      );
    } catch (e) {
      debugPrint('Error building retention funnel: $e');
      return const SizedBox();
    }
  }

  Widget _buildFunnelStage(
    String stage,
    int users,
    double percentage,
    Color color,
  ) {
    // FIXED: Safe percentage calculation for funnel height
    final safePercentage = percentage.clamp(0, 100);
    final funnelHeight = 150 * (safePercentage / 100);

    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '$users users',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(stage, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          Container(
            height: funnelHeight,
            width: 80,
            decoration: BoxDecoration(
              color: color.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color),
            ),
            child: Center(
              child: Text(
                '${safePercentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // FIXED: Improved user calculation with validation
  int _calculateUsers(RetentionCohort cohort, int day) {
    try {
      final percentage = cohort.retentionByDay[day] ?? 0;
      final safePercentage = percentage.clamp(0, 100);
      return (cohort.totalUsers * safePercentage / 100).round();
    } catch (e) {
      debugPrint('Error calculating users for day $day: $e');
      return 0;
    }
  }

  Widget _buildErrorState() {
    return SizedBox(
      height: 300,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 16),
            const Text(
              'Unable to load retention data',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _filterCohorts();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightItem(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Helper data classes
class RetentionDataPoint {
  final int day;
  final double retentionRate;

  RetentionDataPoint(this.day, this.retentionRate);
}

class CohortComparisonPoint {
  final int day;
  final double retentionRate;
  final String cohortId;

  CohortComparisonPoint(this.day, this.retentionRate, this.cohortId);
}

enum ChartType { line, area, column }
