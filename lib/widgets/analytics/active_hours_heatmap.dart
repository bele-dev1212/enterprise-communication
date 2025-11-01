import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../../models/analytics_model.dart';

class ActiveHoursHeatmap extends StatefulWidget {
  final Map<String, List<int>> heatmapData;
  final DateTimeRange dateRange;
  final Function(String, String) onCellTap;
  final bool showIntensityScale;
  final bool interactive;

  const ActiveHoursHeatmap({
    Key? key,
    required this.heatmapData,
    required this.dateRange,
    required this.onCellTap,
    this.showIntensityScale = true,
    this.interactive = true,
  }) : super(key: key);

  @override
  _ActiveHoursHeatmapState createState() => _ActiveHoursHeatmapState();
}

class _ActiveHoursHeatmapState extends State<ActiveHoursHeatmap> {
  String? _selectedDay;
  String? _selectedHour;
  Map<String, List<int>> _filteredData = {};
  int _maxActivity = 0;
  int _minActivity = 0;
  bool _showFeatureBreakdown = false;

  @override
  void initState() {
    super.initState();
    _processHeatmapData();
  }

  @override
  void didUpdateWidget(ActiveHoursHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.heatmapData != widget.heatmapData) {
      _processHeatmapData();
    }
  }

  void _processHeatmapData() {
    _filteredData = Map.from(widget.heatmapData);

    // Calculate min and max for color scaling
    final allValues = _filteredData.values
        .expand((hourList) => hourList)
        .where((value) => value > 0)
        .toList();

    _maxActivity = allValues.isNotEmpty
        ? allValues.reduce((a, b) => a > b ? a : b)
        : 0;
    _minActivity = allValues.isNotEmpty
        ? allValues.reduce((a, b) => a < b ? a : b)
        : 0;
  }

  List<String> get _days => const [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  List<String> get _hours =>
      List.generate(24, (index) => index.toString().padLeft(2, '0'));

  String _getDayDisplay(String day) {
    switch (day) {
      case 'monday':
        return 'Mon';
      case 'tuesday':
        return 'Tue';
      case 'wednesday':
        return 'Wed';
      case 'thursday':
        return 'Thu';
      case 'friday':
        return 'Fri';
      case 'saturday':
        return 'Sat';
      case 'sunday':
        return 'Sun';
      default:
        return day;
    }
  }

  String _getHourDisplay(String hour) {
    final int hourInt = int.parse(hour);
    if (hourInt == 0) return '12 AM';
    if (hourInt < 12) return '$hourInt AM';
    if (hourInt == 12) return '12 PM';
    return '${hourInt - 12} PM';
  }

  Color _getCellColor(int value) {
    if (value == 0) return Colors.grey[100]!;

    final double normalizedValue = _maxActivity > _minActivity
        ? (value - _minActivity) / (_maxActivity - _minActivity)
        : 0.0;

    // Green to red gradient based on intensity
    if (normalizedValue < 0.3) {
      return Colors.green[100]!;
    } else if (normalizedValue < 0.6) {
      return Colors.green[400]!;
    } else if (normalizedValue < 0.8) {
      return Colors.orange[400]!;
    } else {
      return Colors.red[600]!;
    }
  }

  String _getIntensityLabel(double intensity) {
    if (intensity < 0.3) return 'Low';
    if (intensity < 0.6) return 'Medium';
    if (intensity < 0.8) return 'High';
    return 'Peak';
  }

  void _onCellTap(String day, String hour) {
    if (!widget.interactive) return;

    setState(() {
      _selectedDay = day;
      _selectedHour = hour;
    });

    widget.onCellTap(day, hour);
    _showCellDetails(day, hour);
  }

  void _showCellDetails(String day, String hour) {
    final hourIndex = int.parse(hour);
    final activity = _filteredData[day]?[hourIndex] ?? 0;

    showModalBottomSheet(
      context: context,
      builder: (context) => _buildCellDetailSheet(day, hour, activity),
    );
  }

  Widget _buildCellDetailSheet(String day, String hour, int activity) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              '${_getDayDisplay(day)} at ${_getHourDisplay(hour)}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow('Total Activity', '$activity users'),
          _buildDetailRow(
            'Intensity Level',
            _getIntensityLabel(
              _maxActivity > 0 ? activity / _maxActivity : 0.0,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Activity Breakdown:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildActivityBreakdown(day, hour),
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

  Widget _buildActivityBreakdown(String day, String hour) {
    final hourIndex = int.parse(hour);
    final activity = _filteredData[day]?[hourIndex] ?? 0;

    return Column(
      children: [
        _buildBreakdownRow('Hourly Activity', activity),
        _buildBreakdownRow('Daily Average', _getDailyAverage(day)),
        _buildBreakdownRow('Weekly Average', _getWeeklyAverage()),
      ],
    );
  }

  int _getDailyAverage(String day) {
    final dayData = _filteredData[day] ?? [];
    if (dayData.isEmpty) return 0;
    return (dayData.reduce((a, b) => a + b) / dayData.length).round();
  }

  int _getWeeklyAverage() {
    int total = 0;
    int count = 0;

    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      total += dayData.fold(0, (sum, value) => sum + value);
      count += dayData.length;
    }

    return count > 0 ? (total / count).round() : 0;
  }

  Widget _buildBreakdownRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$value',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value, style: const TextStyle(color: Colors.blue)),
        ],
      ),
    );
  }

  void _toggleFeatureBreakdown() {
    setState(() {
      _showFeatureBreakdown = !_showFeatureBreakdown;
    });
  }

  void _exportHeatmapData() {
    // Implement export functionality
    _showExportDialog();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Heatmap Data'),
        content: const Text('Choose export format:'),
        actions: [
          TextButton(
            onPressed: () => _exportToImage(),
            child: const Text('As Image'),
          ),
          TextButton(
            onPressed: () => _exportToCSV(),
            child: const Text('As CSV'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _exportToImage() {
    // Implement image export
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Heatmap exported as image')));
  }

  void _exportToCSV() {
    // Implement CSV export
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Heatmap data exported to CSV')),
    );
  }

  Map<String, int> _getPeakHours() {
    final peakHours = <String, int>{};
    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      if (dayData.isNotEmpty) {
        final peakValue = dayData.reduce((a, b) => a > b ? a : b);
        peakHours[day] = peakValue;
      }
    }
    return peakHours;
  }

  @override
  Widget build(BuildContext context) {
    final peakHours = _getPeakHours();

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

            // Peak Hours Summary
            _buildPeakHoursSummary(peakHours),
            const SizedBox(height: 20),

            // Intensity Scale
            if (widget.showIntensityScale) ...[
              _buildIntensityScale(),
              const SizedBox(height: 16),
            ],

            // Main Heatmap Grid
            _buildHeatmapGrid(),
            const SizedBox(height: 16),

            // Feature Breakdown Toggle (simplified)
            _buildFeatureBreakdownToggle(),

            // Feature Breakdown View (simplified)
            if (_showFeatureBreakdown) _buildFeatureBreakdownView(),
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
            'Active Hours Heatmap',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.download, size: 20),
          onPressed: _exportHeatmapData,
          tooltip: 'Export Data',
        ),
        IconButton(
          icon: const Icon(Icons.insights, size: 20),
          onPressed: _showHeatmapInsights,
          tooltip: 'View Insights',
        ),
      ],
    );
  }

  Widget _buildPeakHoursSummary(Map<String, int> peakHours) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Peak Activity Hours',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _days
                .map((day) {
                  final peakValue = peakHours[day] ?? 0;
                  final dayData = _filteredData[day] ?? [];
                  if (dayData.isEmpty) return const SizedBox.shrink();

                  final peakHourIndex = dayData.indexOf(peakValue);
                  final peakHour = peakHourIndex.toString().padLeft(2, '0');

                  return _buildPeakHourChip(day, peakHour, peakValue);
                })
                .whereType<Widget>()
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPeakHourChip(String day, String hour, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _getDayDisplay(day),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 4),
          Text(_getHourDisplay(hour), style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              value.toString(),
              style: const TextStyle(fontSize: 10, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntensityScale() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Activity Intensity:',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildIntensityItem('Low', Colors.green[100]!),
            _buildIntensityItem('Medium', Colors.green[400]!),
            _buildIntensityItem('High', Colors.orange[400]!),
            _buildIntensityItem('Peak', Colors.red[600]!),
            const Spacer(),
            Text(
              'Max: $_maxActivity users',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIntensityItem(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: Colors.grey[300]!),
            ),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildHeatmapGrid() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hour labels row
          Padding(
            padding: const EdgeInsets.only(left: 60),
            child: Row(
              children: _hours
                  .map(
                    (hour) => SizedBox(
                      width: 30,
                      child: Text(
                        _getHourDisplay(hour).replaceAll(' ', '\n'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 10, height: 1.2),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Heatmap rows
          ..._days.map((day) => _buildHeatmapRow(day)),
        ],
      ),
    );
  }

  Widget _buildHeatmapRow(String day) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          // Day label
          SizedBox(
            width: 60,
            child: Text(
              _getDayDisplay(day),
              style: TextStyle(
                fontWeight: _selectedDay == day
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: _selectedDay == day ? Colors.blue : Colors.black,
              ),
            ),
          ),

          // Heatmap cells
          ..._hours.map((hour) => _buildHeatmapCell(day, hour)),
        ],
      ),
    );
  }

  Widget _buildHeatmapCell(String day, String hour) {
    final hourIndex = int.parse(hour);
    final activity = _filteredData[day]?[hourIndex] ?? 0;
    final isSelected = _selectedDay == day && _selectedHour == hour;

    return GestureDetector(
      onTap: () => _onCellTap(day, hour),
      child: Container(
        width: 30,
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: _getCellColor(activity),
          borderRadius: BorderRadius.circular(4),
          border: isSelected
              ? Border.all(color: Colors.blue, width: 2)
              : Border.all(color: Colors.grey[300]!),
        ),
        child: Center(
          child: Text(
            activity > 0 ? activity.toString() : '',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: activity > (_maxActivity * 0.6)
                  ? Colors.white
                  : Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureBreakdownToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: _toggleFeatureBreakdown,
          icon: Icon(
            _showFeatureBreakdown ? Icons.visibility_off : Icons.visibility,
          ),
          label: Text(
            _showFeatureBreakdown
                ? 'Hide Activity Analysis'
                : 'Show Activity Analysis',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue[50],
            foregroundColor: Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureBreakdownView() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Activity Analysis',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildAnalysisItem(
            'Total Weekly Activity',
            _getTotalWeeklyActivity(),
          ),
          _buildAnalysisItem(
            'Average Daily Activity',
            _getAverageDailyActivity(),
          ),
          _buildAnalysisItem('Peak Hour Activity', _getPeakHourActivity()),
          _buildAnalysisItem('Lowest Activity Hour', _getLowestActivityHour()),
        ],
      ),
    );
  }

  Widget _buildAnalysisItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getTotalWeeklyActivity() {
    int total = 0;
    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      total += dayData.fold(0, (sum, value) => sum + value);
    }
    return '$total users';
  }

  String _getAverageDailyActivity() {
    int total = 0;
    int count = 0;
    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      total += dayData.fold(0, (sum, value) => sum + value);
      count += dayData.length;
    }
    final average = count > 0 ? (total / count).round() : 0;
    return '$average users/hour';
  }

  String _getPeakHourActivity() {
    int maxActivity = 0;
    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      if (dayData.isNotEmpty) {
        final dayMax = dayData.reduce((a, b) => a > b ? a : b);
        if (dayMax > maxActivity) maxActivity = dayMax;
      }
    }
    return '$maxActivity users';
  }

  String _getLowestActivityHour() {
    int minActivity = _maxActivity;
    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      if (dayData.isNotEmpty) {
        final dayMin = dayData.reduce((a, b) => a < b ? a : b);
        if (dayMin < minActivity) minActivity = dayMin;
      }
    }
    return '$minActivity users';
  }

  void _showHeatmapInsights() {
    final peakHours = _getPeakHours();
    final totalActivity = _filteredData.values
        .expand((hourList) => hourList)
        .fold(0, (sum, value) => sum + value);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Heatmap Insights'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              _buildInsightItem(
                Icons.schedule,
                'Peak Usage Time',
                'Most active: ${_findGlobalPeakTime()}',
                Colors.blue,
              ),
              _buildInsightItem(
                Icons.weekend,
                'Weekend Pattern',
                'Weekend activity: ${_getWeekendVsWeekday()}% of weekday',
                Colors.green,
              ),
              _buildInsightItem(
                Icons.nightlight,
                'Night Activity',
                'After-hours usage: ${_getNightActivity()} users',
                Colors.purple,
              ),
              _buildInsightItem(
                Icons.work,
                'Business Hours',
                '9AM-5PM activity: ${_getBusinessHoursActivity()}% of total',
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

  String _findGlobalPeakTime() {
    int maxActivity = 0;
    String peakDay = '';
    String peakHour = '';

    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      for (int hour = 0; hour < dayData.length; hour++) {
        final activity = dayData[hour];
        if (activity > maxActivity) {
          maxActivity = activity;
          peakDay = day;
          peakHour = hour.toString().padLeft(2, '0');
        }
      }
    }

    return '${_getDayDisplay(peakDay)} ${_getHourDisplay(peakHour)} ($maxActivity users)';
  }

  double _getWeekendVsWeekday() {
    final weekendDays = ['saturday', 'sunday'];
    final weekdayDays = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
    ];

    final weekendActivity = _sumActivityForDays(weekendDays);
    final weekdayActivity = _sumActivityForDays(weekdayDays);

    return weekdayActivity > 0 ? (weekendActivity / weekdayActivity * 100) : 0;
  }

  int _sumActivityForDays(List<String> days) {
    return days.fold(0, (sum, day) {
      final dayData = _filteredData[day] ?? [];
      return sum + dayData.fold(0, (s, v) => s + v);
    });
  }

  int _getNightActivity() {
    final nightHours = ['22', '23', '00', '01', '02', '03', '04', '05'];
    return _sumActivityForHours(nightHours);
  }

  int _getBusinessHoursActivity() {
    final businessHours = [
      '09',
      '10',
      '11',
      '12',
      '13',
      '14',
      '15',
      '16',
      '17',
    ];
    final totalActivity = _sumActivityForHours(_hours);
    final businessActivity = _sumActivityForHours(businessHours);

    return totalActivity > 0
        ? (businessActivity / totalActivity * 100).round()
        : 0;
  }

  int _sumActivityForHours(List<String> hours) {
    int total = 0;
    for (final day in _days) {
      final dayData = _filteredData[day] ?? [];
      for (final hour in hours) {
        final hourIndex = int.parse(hour);
        if (hourIndex < dayData.length) {
          total += dayData[hourIndex];
        }
      }
    }
    return total;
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
