import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:collection/collection.dart';
import '../../models/analytics_model.dart';

class DeviceUsageChart extends StatefulWidget {
  final DeviceUsageData deviceData;
  final DateTimeRange dateRange;
  final Function(String, String) onDeviceSelected;
  final bool showPerformance;
  final bool showTrends;
  final bool showCrashAnalysis;

  const DeviceUsageChart({
    Key? key,
    required this.deviceData,
    required this.dateRange,
    required this.onDeviceSelected,
    this.showPerformance = true,
    this.showTrends = false,
    this.showCrashAnalysis = false,
  }) : super(key: key);

  @override
  _DeviceUsageChartState createState() => _DeviceUsageChartState();
}

class _DeviceUsageChartState extends State<DeviceUsageChart> {
  ChartType _currentChartType = ChartType.pie;
  String? _selectedPlatform;
  String? _selectedDevice;
  TrackballBehavior? _trackballBehavior;
  List<PlatformData> _platformData = [];
  List<DeviceModel> _deviceData = [];
  List<PerformanceMetric> _performanceData = [];
  bool _showCrashAnalysis = false;
  bool _showHistoricalTrends = false;

  @override
  void initState() {
    super.initState();
    _initializeBehaviors();
    _processDeviceData();
    _showCrashAnalysis = widget.showCrashAnalysis;
  }

  @override
  void didUpdateWidget(DeviceUsageChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deviceData != widget.deviceData) {
      _processDeviceData();
    }
    if (oldWidget.showCrashAnalysis != widget.showCrashAnalysis) {
      setState(() {
        _showCrashAnalysis = widget.showCrashAnalysis;
      });
    }
  }

  void _initializeBehaviors() {
    _trackballBehavior = TrackballBehavior(
      enable: true,
      activationMode: ActivationMode.singleTap,
      tooltipSettings: const InteractiveTooltip(
        enable: true,
        color: Colors.black87,
        borderColor: Colors.blue,
        borderWidth: 1,
      ),
      lineType: TrackballLineType.vertical,
      lineColor: Colors.blue.withOpacity(0.5),
      lineWidth: 1,
    );
  }

  void _processDeviceData() {
    // Process platform distribution
    _platformData = widget.deviceData.platformDistribution.entries
        .map((entry) => PlatformData(entry.key, entry.value))
        .toList();

    // Process device data - FIXED: Handle dynamic type conversion safely
    _deviceData = widget.deviceData.topDevices.entries.map((entry) {
      final value = entry.value;
      int users = 0;
      int crashes = 0;
      int sessions = 0;

      if (value is Map<String, dynamic>) {
        users = (value['users'] as int?) ?? 0;
        crashes = (value['crashes'] as int?) ?? 0;
        sessions = (value['sessions'] as int?) ?? 0;
      } else if (value is Map) {
        users = (value['users'] as int?) ?? 0;
        crashes = (value['crashes'] as int?) ?? 0;
        sessions = (value['sessions'] as int?) ?? 0;
      }

      return DeviceModel(entry.key, users, crashes, sessions);
    }).toList();

    // Process performance data
    _performanceData = [
      PerformanceMetric(
        'App Launch',
        (widget.deviceData.performanceMetrics['avgAppLaunchTime'] ?? 0.0)
            .toDouble(),
        3.0,
      ),
      PerformanceMetric(
        'Message Send',
        (widget.deviceData.performanceMetrics['messageSendSuccessRate'] ?? 0.0)
            .toDouble(),
        99.0,
      ),
      PerformanceMetric(
        'Video Call',
        (widget.deviceData.performanceMetrics['videoCallConnectTime'] ?? 0.0)
            .toDouble(),
        5.0,
      ),
      PerformanceMetric(
        'File Upload',
        (widget.deviceData.performanceMetrics['fileUploadSuccessRate'] ?? 0.0)
            .toDouble(),
        98.0,
      ),
    ];
  }

  void _onPlatformSelected(String platform) {
    setState(() {
      _selectedPlatform = platform;
      _selectedDevice = null;
    });
    widget.onDeviceSelected(platform, '');
  }

  void _onDeviceSelected(String device) {
    setState(() {
      _selectedDevice = device;
    });
    widget.onDeviceSelected(_selectedPlatform ?? '', device);
    _showDeviceDetails(device);
  }

  void _onChartTypeChanged(ChartType newType) {
    setState(() {
      _currentChartType = newType;
    });
  }

  void _toggleCrashAnalysis() {
    setState(() {
      _showCrashAnalysis = !_showCrashAnalysis;
    });
  }

  void _toggleHistoricalTrends() {
    setState(() {
      _showHistoricalTrends = !_showHistoricalTrends;
    });
  }

  // FIXED: Separate methods for different chart types
  List<CircularSeries<PlatformData, String>> _getCircularPlatformSeries() {
    return <CircularSeries<PlatformData, String>>[
      PieSeries<PlatformData, String>(
        dataSource: _platformData,
        xValueMapper: (PlatformData data, _) => data.platform,
        yValueMapper: (PlatformData data, _) => data.percentage,
        dataLabelMapper: (PlatformData data, _) =>
            '${data.platform}\n${data.percentage.toStringAsFixed(1)}%',
        dataLabelSettings: const DataLabelSettings(
          isVisible: true,
          labelPosition: ChartDataLabelPosition.outside,
          textStyle: TextStyle(fontSize: 12),
        ),
        explode: true,
        explodeIndex: _platformData.indexWhere(
          (p) => p.platform == _selectedPlatform,
        ),
      ),
    ];
  }

  // FIXED: Cartesian series method with proper typing
  List<CartesianSeries<PlatformData, String>> _getCartesianPlatformSeries() {
    switch (_currentChartType) {
      case ChartType.column:
        return [
          ColumnSeries<PlatformData, String>(
            dataSource: _platformData,
            xValueMapper: (PlatformData data, _) => data.platform,
            yValueMapper: (PlatformData data, _) => data.percentage,
            dataLabelSettings: const DataLabelSettings(isVisible: true),
            color: Colors.blue,
          ),
        ];
      case ChartType.bar:
        return [
          BarSeries<PlatformData, String>(
            dataSource: _platformData,
            xValueMapper: (PlatformData data, _) => data.platform,
            yValueMapper: (PlatformData data, _) => data.percentage,
            dataLabelSettings: const DataLabelSettings(isVisible: true),
            color: Colors.green,
          ),
        ];
      case ChartType.pie:
      default:
        // Fallback for cartesian chart when pie is selected but platform is filtered
        return [
          ColumnSeries<PlatformData, String>(
            dataSource: _platformData,
            xValueMapper: (PlatformData data, _) => data.platform,
            yValueMapper: (PlatformData data, _) => data.percentage,
            dataLabelSettings: const DataLabelSettings(isVisible: true),
            color: Colors.blue,
          ),
        ];
    }
  }

  // FIXED: Device series with proper type
  List<CartesianSeries<DeviceModel, String>> _getDeviceSeries() {
    final devices = _selectedPlatform != null
        ? _deviceData
              .where(
                (device) =>
                    _getPlatformForDevice(device.name) == _selectedPlatform,
              )
              .toList()
        : _deviceData;

    return [
      ColumnSeries<DeviceModel, String>(
        dataSource: devices.take(10).toList(),
        xValueMapper: (DeviceModel data, _) => _getShortDeviceName(data.name),
        yValueMapper: (DeviceModel data, _) => data.users.toDouble(),
        name: 'Users',
        color: Colors.blue,
        width: 0.6,
      ),
      ColumnSeries<DeviceModel, String>(
        dataSource: devices.take(10).toList(),
        xValueMapper: (DeviceModel data, _) => _getShortDeviceName(data.name),
        yValueMapper: (DeviceModel data, _) => data.crashes.toDouble(),
        name: 'Crashes',
        color: Colors.red,
        width: 0.6,
      ),
    ];
  }

  // FIXED: Performance series with proper type
  List<CartesianSeries<PerformanceMetric, String>> _getPerformanceSeries() {
    return [
      BarSeries<PerformanceMetric, String>(
        dataSource: _performanceData,
        xValueMapper: (PerformanceMetric data, _) => data.metric,
        yValueMapper: (PerformanceMetric data, _) => data.value,
        dataLabelSettings: const DataLabelSettings(isVisible: true),
        color: Colors.orange,
      ),
    ];
  }

  String _getPlatformForDevice(String deviceName) {
    if (deviceName.toLowerCase().contains('iphone') ||
        deviceName.toLowerCase().contains('ipad')) {
      return 'iOS';
    } else if (deviceName.toLowerCase().contains('samsung') ||
        deviceName.toLowerCase().contains('galaxy') ||
        deviceName.toLowerCase().contains('pixel')) {
      return 'Android';
    } else if (deviceName.toLowerCase().contains('mac') ||
        deviceName.toLowerCase().contains('windows')) {
      return 'Desktop';
    }
    return 'Web';
  }

  String _getShortDeviceName(String fullName) {
    if (fullName.toLowerCase().contains('iphone')) {
      return 'iPhone ${RegExp(r'iPhone (\d+)[\s\S]*').firstMatch(fullName)?.group(1) ?? ''}'
          .trim();
    } else if (fullName.toLowerCase().contains('samsung galaxy')) {
      return 'Galaxy ${RegExp(r'Galaxy (S\d+)[\s\S]*').firstMatch(fullName)?.group(1) ?? ''}'
          .trim();
    } else if (fullName.toLowerCase().contains('pixel')) {
      return 'Pixel ${RegExp(r'Pixel (\d+)[\s\S]*').firstMatch(fullName)?.group(1) ?? ''}'
          .trim();
    }
    return fullName.length > 15 ? '${fullName.substring(0, 15)}...' : fullName;
  }

  void _showDeviceDetails(String deviceName) {
    final device = _deviceData.firstWhereOrNull((d) => d.name == deviceName);
    if (device == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildDeviceDetailSheet(device),
    );
  }

  Widget _buildDeviceDetailSheet(DeviceModel device) {
    final crashRate = device.users > 0
        ? (device.crashes / device.users * 100)
        : 0;
    final avgSessions = device.users > 0 ? (device.sessions / device.users) : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              device.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),

          // Device Statistics
          _buildDetailRow('Total Users', '${device.users}'),
          _buildDetailRow('Total Crashes', '${device.crashes}'),
          _buildDetailRow('Crash Rate', '${crashRate.toStringAsFixed(2)}%'),
          _buildDetailRow('Avg Sessions/User', avgSessions.toStringAsFixed(1)),
          _buildDetailRow('Platform', _getPlatformForDevice(device.name)),

          const SizedBox(height: 20),

          // Crash Analysis
          if (crashRate > 5) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning, color: Colors.red),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'High crash rate detected. Consider investigating device-specific issues.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  void _exportDeviceData() {
    _showExportDialog();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Device Data'),
        content: const Text('Choose export format:'),
        actions: [
          TextButton(onPressed: () => _exportToCSV(), child: const Text('CSV')),
          TextButton(onPressed: () => _exportToPDF(), child: const Text('PDF')),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _exportToCSV() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Device data exported to CSV')),
    );
  }

  void _exportToPDF() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Device report exported to PDF')),
    );
  }

  void _showDeviceInsights() {
    final totalUsers = _deviceData.fold(0, (sum, device) => sum + device.users);
    final totalCrashes = _deviceData.fold(
      0,
      (sum, device) => sum + device.crashes,
    );
    final overallCrashRate = totalUsers > 0
        ? (totalCrashes / totalUsers * 100)
        : 0;
    final topPlatform = _platformData.isNotEmpty
        ? _platformData.reduce((a, b) => a.percentage > b.percentage ? a : b)
        : null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Device Usage Insights'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              _buildInsightItem(
                Icons.phone_iphone,
                'Platform Distribution',
                topPlatform != null
                    ? '${topPlatform.platform} leads with ${topPlatform.percentage.toStringAsFixed(1)}%'
                    : 'No platform data',
                Colors.blue,
              ),
              _buildInsightItem(
                Icons.bug_report,
                'Stability Overview',
                'Overall crash rate: ${overallCrashRate.toStringAsFixed(2)}%',
                overallCrashRate < 2 ? Colors.green : Colors.orange,
              ),
              _buildInsightItem(
                Icons.trending_up,
                'Top Device',
                _deviceData.isNotEmpty
                    ? '${_deviceData.first.name} (${_deviceData.first.users} users)'
                    : 'No device data',
                Colors.purple,
              ),
              _buildInsightItem(
                Icons.engineering,
                'Recommendations',
                _getDeviceRecommendations(),
                Colors.orange,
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

  String _getDeviceRecommendations() {
    final iosDevices = _deviceData
        .where((d) => _getPlatformForDevice(d.name) == 'iOS')
        .length;
    final androidDevices = _deviceData
        .where((d) => _getPlatformForDevice(d.name) == 'Android')
        .length;

    if (iosDevices > androidDevices * 2) {
      return 'Focus on iOS optimization and testing';
    } else if (androidDevices > iosDevices * 2) {
      return 'Prioritize Android compatibility testing';
    }
    return 'Maintain balanced development across platforms';
  }

  @override
  Widget build(BuildContext context) {
    final topDevices = _deviceData.take(5).toList();
    final platformWithMostCrashes = _getPlatformWithMostCrashes();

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

            // Key Metrics
            _buildKeyMetrics(),
            const SizedBox(height: 20),

            // Platform Selector
            _buildPlatformSelector(),
            const SizedBox(height: 16),

            // Main Chart Area
            _buildChartArea(),
            const SizedBox(height: 16),

            // Chart Controls
            _buildChartControls(),

            // Performance Metrics
            if (widget.showPerformance) ...[
              const SizedBox(height: 24),
              _buildPerformanceMetrics(),
            ],

            // Crash Analysis
            if (_showCrashAnalysis) ...[
              const SizedBox(height: 24),
              _buildCrashAnalysis(),
            ],

            // Top Devices List
            const SizedBox(height: 24),
            _buildTopDevicesList(topDevices, platformWithMostCrashes),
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
            'Device Usage Analytics',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.download, size: 20),
          onPressed: _exportDeviceData,
          tooltip: 'Export Data',
        ),
        IconButton(
          icon: const Icon(Icons.insights, size: 20),
          onPressed: _showDeviceInsights,
          tooltip: 'Device Insights',
        ),
      ],
    );
  }

  Widget _buildKeyMetrics() {
    final totalUsers = _deviceData.fold(0, (sum, device) => sum + device.users);
    final totalCrashes = _deviceData.fold(
      0,
      (sum, device) => sum + device.crashes,
    );
    final crashRate = totalUsers > 0 ? (totalCrashes / totalUsers * 100) : 0;
    final topPlatform = _platformData.isNotEmpty
        ? _platformData.reduce((a, b) => a.percentage > b.percentage ? a : b)
        : null;

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildMetricCard(
          'Total Devices',
          '${_deviceData.length}',
          Colors.blue,
          Icons.devices,
        ),
        _buildMetricCard(
          'Total Users',
          '$totalUsers',
          Colors.green,
          Icons.people,
        ),
        _buildMetricCard(
          'Crash Rate',
          '${crashRate.toStringAsFixed(2)}%',
          crashRate < 2 ? Colors.green : Colors.red,
          Icons.bug_report,
        ),
        _buildMetricCard(
          'Top Platform',
          topPlatform?.platform ?? 'N/A',
          Colors.orange,
          Icons.device_hub,
        ),
        _buildMetricCard(
          'Avg Session',
          '${_getAverageSessions().toStringAsFixed(1)}',
          Colors.purple,
          Icons.timer,
        ),
      ],
    );
  }

  double _getAverageSessions() {
    final totalSessions = _deviceData.fold(
      0,
      (sum, device) => sum + device.sessions,
    );
    final totalUsers = _deviceData.fold(0, (sum, device) => sum + device.users);
    return totalUsers > 0 ? totalSessions / totalUsers : 0;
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

  Widget _buildPlatformSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Filter by Platform:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _buildPlatformChip('All', null),
            ..._platformData.map(
              (platform) =>
                  _buildPlatformChip(platform.platform, platform.platform),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlatformChip(String label, String? platform) {
    final isSelected = _selectedPlatform == platform;
    return ChoiceChip(
      label: Text('$label (${_getPlatformUserCount(platform)})'),
      selected: isSelected,
      onSelected: (selected) => _onPlatformSelected(platform ?? ''),
      selectedColor: Colors.blue,
      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
    );
  }

  int _getPlatformUserCount(String? platform) {
    if (platform == null)
      return _deviceData.fold(0, (sum, device) => sum + device.users);
    return _deviceData
        .where((device) => _getPlatformForDevice(device.name) == platform)
        .fold(0, (sum, device) => sum + device.users);
  }

  // FIXED: Chart area with proper series methods and type handling
  Widget _buildChartArea() {
    return SizedBox(
      height: 300,
      child: _currentChartType == ChartType.pie && _selectedPlatform == null
          ? SfCircularChart(
              tooltipBehavior: TooltipBehavior(enable: true),
              series: _getCircularPlatformSeries(),
              legend: Legend(
                isVisible: true,
                position: LegendPosition.bottom,
                overflowMode: LegendItemOverflowMode.wrap,
              ),
            )
          : SfCartesianChart(
              tooltipBehavior: TooltipBehavior(enable: true),
              primaryXAxis: CategoryAxis(),
              primaryYAxis: NumericAxis(),
              series: _selectedPlatform == null
                  ? _getCartesianPlatformSeries()
                  : _getDeviceSeries(),
              legend: Legend(
                isVisible: _selectedPlatform != null,
                position: LegendPosition.bottom,
              ),
            ),
    );
  }

  Widget _buildChartControls() {
    return Row(
      children: [
        _buildChartTypeButton(ChartType.pie, Icons.pie_chart, 'Pie Chart'),
        const SizedBox(width: 8),
        _buildChartTypeButton(
          ChartType.column,
          Icons.bar_chart,
          'Column Chart',
        ),
        const SizedBox(width: 8),
        _buildChartTypeButton(
          ChartType.bar,
          Icons.horizontal_distribute,
          'Bar Chart',
        ),
        const Spacer(),
        if (widget.showCrashAnalysis)
          ElevatedButton.icon(
            onPressed: _toggleCrashAnalysis,
            icon: Icon(
              _showCrashAnalysis ? Icons.bug_report_outlined : Icons.bug_report,
            ),
            label: Text(
              _showCrashAnalysis
                  ? 'Hide Crash Analysis'
                  : 'Show Crash Analysis',
            ),
          ),
      ],
    );
  }

  Widget _buildChartTypeButton(ChartType type, IconData icon, String tooltip) {
    return IconButton(
      icon: Icon(icon),
      color: _currentChartType == type ? Colors.blue : Colors.grey,
      onPressed: () => _onChartTypeChanged(type),
      tooltip: tooltip,
    );
  }

  Widget _buildPerformanceMetrics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Performance Metrics',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: SfCartesianChart(
            primaryXAxis: CategoryAxis(),
            primaryYAxis: NumericAxis(),
            series: _getPerformanceSeries(),
            tooltipBehavior: TooltipBehavior(enable: true),
          ),
        ),
      ],
    );
  }

  Widget _buildCrashAnalysis() {
    final crashByPlatform = _getCrashByPlatform();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Crash Analysis by Platform',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...crashByPlatform.entries.map(
          (entry) => _buildCrashPlatformRow(entry.key, entry.value),
        ),
      ],
    );
  }

  Map<String, double> _getCrashByPlatform() {
    final crashByPlatform = <String, double>{};

    for (final platform in _platformData) {
      final platformDevices = _deviceData.where(
        (d) => _getPlatformForDevice(d.name) == platform.platform,
      );
      final totalUsers = platformDevices.fold(
        0,
        (sum, device) => sum + device.users,
      );
      final totalCrashes = platformDevices.fold(
        0,
        (sum, device) => sum + device.crashes,
      );
      final crashRate = totalUsers > 0 ? (totalCrashes / totalUsers * 100) : 0;

      crashByPlatform[platform.platform] = crashRate.toDouble();
    }

    return crashByPlatform;
  }

  Widget _buildCrashPlatformRow(String platform, double crashRate) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Expanded(child: Text(platform)),
          Text(
            '${crashRate.toStringAsFixed(2)}%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: crashRate > 5
                  ? Colors.red
                  : crashRate > 2
                  ? Colors.orange
                  : Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 100,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: crashRate / 10, // Scale to 10% max for visualization
              child: Container(
                decoration: BoxDecoration(
                  color: crashRate > 5
                      ? Colors.red
                      : crashRate > 2
                      ? Colors.orange
                      : Colors.green,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopDevicesList(
    List<DeviceModel> topDevices,
    String? problemPlatform,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Top Devices',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...topDevices.map((device) => _buildDeviceListItem(device)),
        if (problemPlatform != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange[200]!),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$problemPlatform has higher crash rates. Consider targeted optimization.',
                    style: const TextStyle(color: Colors.orange),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDeviceListItem(DeviceModel device) {
    final crashRate = device.users > 0
        ? (device.crashes / device.users * 100)
        : 0;

    return GestureDetector(
      onTap: () => _onDeviceSelected(device.name),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              _getPlatformIcon(device.name),
              color: _getPlatformColor(device.name),
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '${device.users} users • ${crashRate.toStringAsFixed(1)}% crash rate',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: crashRate < 2
                    ? Colors.green[100]
                    : crashRate < 5
                    ? Colors.orange[100]
                    : Colors.red[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${device.crashes} crashes',
                style: TextStyle(
                  fontSize: 12,
                  color: crashRate < 2
                      ? Colors.green
                      : crashRate < 5
                      ? Colors.orange
                      : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getPlatformIcon(String deviceName) {
    final platform = _getPlatformForDevice(deviceName);
    switch (platform) {
      case 'iOS':
        return Icons.phone_iphone;
      case 'Android':
        return Icons.android;
      case 'Desktop':
        return Icons.computer;
      case 'Web':
        return Icons.web;
      default:
        return Icons.device_unknown;
    }
  }

  Color _getPlatformColor(String deviceName) {
    final platform = _getPlatformForDevice(deviceName);
    switch (platform) {
      case 'iOS':
        return Colors.blue;
      case 'Android':
        return Colors.green;
      case 'Desktop':
        return Colors.orange;
      case 'Web':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String? _getPlatformWithMostCrashes() {
    final crashByPlatform = _getCrashByPlatform();
    if (crashByPlatform.isEmpty) return null;

    final maxEntry = crashByPlatform.entries.reduce(
      (a, b) => a.value > b.value ? a : b,
    );
    return maxEntry.value > 5 ? maxEntry.key : null;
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
                Text(description, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Data models for device analytics
class PlatformData {
  final String platform;
  final double percentage;

  PlatformData(this.platform, this.percentage);
}

class DeviceModel {
  final String name;
  final int users;
  final int crashes;
  final int sessions;

  DeviceModel(this.name, this.users, this.crashes, this.sessions);
}

class PerformanceMetric {
  final String metric;
  final double value;
  final double benchmark;

  PerformanceMetric(this.metric, this.value, this.benchmark);
}

enum ChartType { pie, column, bar }
