import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';

class AnalyticsDatePicker extends StatefulWidget {
  final DateTimeRange initialRange;
  final Function(DateTimeRange) onRangeChanged;
  final bool showQuickOptions;
  final bool showCompareOption;
  final List<PresetDateRange> customPresets;
  final String? comparePeriodLabel;
  final bool enableSingleDate;

  const AnalyticsDatePicker({
    Key? key,
    required this.initialRange,
    required this.onRangeChanged,
    this.showQuickOptions = true,
    this.showCompareOption = false,
    this.customPresets = const [],
    this.comparePeriodLabel,
    this.enableSingleDate = false,
  }) : super(key: key);

  @override
  _AnalyticsDatePickerState createState() => _AnalyticsDatePickerState();
}

class _AnalyticsDatePickerState extends State<AnalyticsDatePicker> {
  late DateTimeRange _selectedRange;
  late DateTimeRange _compareRange;
  bool _showCompare = false;
  DateRangePickerSelectionMode _selectionMode =
      DateRangePickerSelectionMode.range;
  final DateRangePickerController _datePickerController =
      DateRangePickerController();
  final List<PresetDateRange> _defaultPresets = [];

  @override
  void initState() {
    super.initState();
    _selectedRange = widget.initialRange;
    _compareRange = _calculateCompareRange(widget.initialRange);
    _initializePresets();
    _updateDatePickerSelection();
  }

  void _initializePresets() {
    _defaultPresets.addAll([
      PresetDateRange('Today', _getTodayRange()),
      PresetDateRange('Yesterday', _getYesterdayRange()),
      PresetDateRange('Last 7 Days', _getLast7DaysRange()),
      PresetDateRange('Last 30 Days', _getLast30DaysRange()),
      PresetDateRange('This Month', _getThisMonthRange()),
      PresetDateRange('Last Month', _getLastMonthRange()),
      PresetDateRange('This Quarter', _getThisQuarterRange()),
      PresetDateRange('Last Quarter', _getLastQuarterRange()),
      PresetDateRange('This Year', _getThisYearRange()),
      PresetDateRange('Last Year', _getLastYearRange()),
    ]);

    // Add custom presets if provided
    if (widget.customPresets.isNotEmpty) {
      _defaultPresets.addAll(widget.customPresets);
    }
  }

  // Preset range calculations
  DateTimeRange _getTodayRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day),
      end: DateTime(now.year, now.month, now.day, 23, 59, 59),
    );
  }

  DateTimeRange _getYesterdayRange() {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return DateTimeRange(
      start: DateTime(yesterday.year, yesterday.month, yesterday.day),
      end: DateTime(yesterday.year, yesterday.month, yesterday.day, 23, 59, 59),
    );
  }

  DateTimeRange _getLast7DaysRange() {
    final end = DateTime.now();
    final start = end.subtract(const Duration(days: 6));
    return DateTimeRange(
      start: DateTime(start.year, start.month, start.day),
      end: DateTime(end.year, end.month, end.day, 23, 59, 59),
    );
  }

  DateTimeRange _getLast30DaysRange() {
    final end = DateTime.now();
    final start = end.subtract(const Duration(days: 29));
    return DateTimeRange(
      start: DateTime(start.year, start.month, start.day),
      end: DateTime(end.year, end.month, end.day, 23, 59, 59),
    );
  }

  DateTimeRange _getThisMonthRange() {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0);
    return DateTimeRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month, lastDay.day, 23, 59, 59),
    );
  }

  DateTimeRange _getLastMonthRange() {
    final now = DateTime.now();
    final lastMonth = now.month == 1
        ? DateTime(now.year - 1, 12, 1)
        : DateTime(now.year, now.month - 1, 1);
    final lastDayOfLastMonth = now.month == 1
        ? DateTime(now.year - 1, 12, 31)
        : DateTime(now.year, now.month, 0);
    return DateTimeRange(
      start: lastMonth,
      end: DateTime(
        lastDayOfLastMonth.year,
        lastDayOfLastMonth.month,
        lastDayOfLastMonth.day,
        23,
        59,
        59,
      ),
    );
  }

  DateTimeRange _getThisQuarterRange() {
    final now = DateTime.now();
    final quarterStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
    final quarterEndMonth = quarterStartMonth + 2;
    final quarterEnd = DateTime(now.year, quarterEndMonth + 1, 0);
    return DateTimeRange(
      start: DateTime(now.year, quarterStartMonth, 1),
      end: DateTime(
        quarterEnd.year,
        quarterEnd.month,
        quarterEnd.day,
        23,
        59,
        59,
      ),
    );
  }

  DateTimeRange _getLastQuarterRange() {
    final now = DateTime.now();
    final currentQuarterStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
    final lastQuarterStartMonth = currentQuarterStartMonth - 3;
    final lastQuarterYear = lastQuarterStartMonth <= 0
        ? now.year - 1
        : now.year;
    final adjustedStartMonth = lastQuarterStartMonth <= 0
        ? lastQuarterStartMonth + 12
        : lastQuarterStartMonth;
    final quarterEndMonth = adjustedStartMonth + 2;
    final quarterEnd = DateTime(lastQuarterYear, quarterEndMonth + 1, 0);
    return DateTimeRange(
      start: DateTime(lastQuarterYear, adjustedStartMonth, 1),
      end: DateTime(
        quarterEnd.year,
        quarterEnd.month,
        quarterEnd.day,
        23,
        59,
        59,
      ),
    );
  }

  DateTimeRange _getThisYearRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, 1, 1),
      end: DateTime(now.year, 12, 31, 23, 59, 59),
    );
  }

  DateTimeRange _getLastYearRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year - 1, 1, 1),
      end: DateTime(now.year - 1, 12, 31, 23, 59, 59),
    );
  }

  DateTimeRange _calculateCompareRange(DateTimeRange baseRange) {
    final duration = baseRange.end.difference(baseRange.start);
    return DateTimeRange(
      start: baseRange.start.subtract(duration + const Duration(days: 1)),
      end: baseRange.start.subtract(const Duration(days: 1)),
    );
  }

  void _onPresetSelected(PresetDateRange preset) {
    setState(() {
      _selectedRange = preset.range;
      _compareRange = _calculateCompareRange(_selectedRange);
    });
    _updateDatePickerSelection();
    widget.onRangeChanged(_selectedRange);
  }

  void _onDateRangeChanged(DateRangePickerSelectionChangedArgs args) {
    if (args.value is PickerDateRange) {
      final PickerDateRange range = args.value;
      if (range.startDate != null && range.endDate != null) {
        setState(() {
          _selectedRange = DateTimeRange(
            start: range.startDate!,
            end: DateTime(
              range.endDate!.year,
              range.endDate!.month,
              range.endDate!.day,
              23,
              59,
              59,
            ),
          );
          _compareRange = _calculateCompareRange(_selectedRange);
        });
        widget.onRangeChanged(_selectedRange);
      }
    } else if (args.value is DateTime && widget.enableSingleDate) {
      final DateTime selectedDate = args.value;
      setState(() {
        _selectedRange = DateTimeRange(
          start: selectedDate,
          end: DateTime(
            selectedDate.year,
            selectedDate.month,
            selectedDate.day,
            23,
            59,
            59,
          ),
        );
        _compareRange = _calculateCompareRange(_selectedRange);
      });
      widget.onRangeChanged(_selectedRange);
    }
  }

  void _updateDatePickerSelection() {
    _datePickerController.selectedDate = _selectedRange.start;
    _datePickerController.selectedRange = PickerDateRange(
      _selectedRange.start,
      _selectedRange.end,
    );
  }

  void _toggleComparePeriod() {
    setState(() {
      _showCompare = !_showCompare;
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = _selectionMode == DateRangePickerSelectionMode.range
          ? DateRangePickerSelectionMode.single
          : DateRangePickerSelectionMode.range;
    });
  }

  void _applyCustomRange() {
    widget.onRangeChanged(_selectedRange);
    Navigator.of(context).pop();
  }

  void _showCustomRangeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom Date Range'),
        content: SizedBox(
          width: double.maxFinite,
          child: _buildDateRangePicker(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(onPressed: _applyCustomRange, child: const Text('Apply')),
        ],
      ),
    );
  }

  String _formatDateRange(DateTimeRange range) {
    final startFormat = DateFormat('MMM dd, yyyy');
    final endFormat = DateFormat('MMM dd, yyyy');
    return '${startFormat.format(range.start)} - ${endFormat.format(range.end)}';
  }

  String _getDurationLabel(DateTimeRange range) {
    final days = range.end.difference(range.start).inDays + 1;
    if (days == 1) return '1 day';
    if (days <= 31) return '$days days';
    if (days <= 365) return '${(days / 30).round()} months';
    return '${(days / 365).round()} years';
  }

  void _copyToClipboard() {
    final text = _formatDateRange(_selectedRange);
    // In a real app, you'd use Clipboard.setData
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Copied: $text')));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(),
            const SizedBox(height: 16),

            // Selected Range Display
            _buildRangeDisplay(),
            const SizedBox(height: 16),

            // Quick Options
            if (widget.showQuickOptions) ...[
              _buildQuickOptions(),
              const SizedBox(height: 16),
            ],

            // Compare Period Toggle
            if (widget.showCompareOption) ...[
              _buildCompareOption(),
              const SizedBox(height: 16),
            ],

            // Custom Range Picker
            _buildCustomRangeSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.calendar_today, size: 20, color: Colors.blue),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Date Range Selector',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        if (widget.enableSingleDate)
          IconButton(
            icon: Icon(
              _selectionMode == DateRangePickerSelectionMode.single
                  ? Icons.calendar_view_day
                  : Icons.calendar_view_week,
            ),
            onPressed: _toggleSelectionMode,
            tooltip: _selectionMode == DateRangePickerSelectionMode.single
                ? 'Switch to Range Selection'
                : 'Switch to Single Date',
          ),
        IconButton(
          icon: const Icon(Icons.content_copy),
          onPressed: _copyToClipboard,
          tooltip: 'Copy Date Range',
        ),
      ],
    );
  }

  Widget _buildRangeDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.date_range, size: 16, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Selected Range:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatDateRange(_selectedRange),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _getDurationLabel(_selectedRange),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${_selectedRange.end.difference(_selectedRange.start).inDays + 1} days',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Select:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _defaultPresets
              .map((preset) => _buildPresetChip(preset))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildPresetChip(PresetDateRange preset) {
    final isSelected =
        _selectedRange.start == preset.range.start &&
        _selectedRange.end == preset.range.end;

    return FilterChip(
      label: Text(preset.label),
      selected: isSelected,
      onSelected: (selected) => _onPresetSelected(preset),
      backgroundColor: Colors.grey[200],
      selectedColor: Colors.blue[200],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey[700],
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildCompareOption() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.compare, size: 16, color: Colors.orange),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Compare With Previous Period',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Switch(
                value: _showCompare,
                onChanged: (value) => setState(() => _showCompare = value),
                activeColor: Colors.orange,
              ),
            ],
          ),
          if (_showCompare) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comparison Period:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[800],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDateRange(_compareRange),
                    style: TextStyle(fontSize: 12, color: Colors.orange[800]),
                  ),
                  Text(
                    'Same duration as selected range',
                    style: TextStyle(fontSize: 10, color: Colors.orange[600]),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomRangeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Custom Range:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showCustomRangeDialog,
                icon: const Icon(Icons.calendar_month),
                label: const Text('Select Custom Range'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildDateRangeSummary(),
      ],
    );
  }

  Widget _buildDateRangePicker() {
    return SizedBox(
      height: 400,
      child: SfDateRangePicker(
        controller: _datePickerController,
        selectionMode: _selectionMode,
        onSelectionChanged: _onDateRangeChanged,
        showNavigationArrow: true,
        enableMultiView: true,
        minDate: DateTime(2020, 1, 1),
        maxDate: DateTime.now(),
        monthViewSettings: const DateRangePickerMonthViewSettings(
          enableSwipeSelection: false,
        ),
        monthCellStyle: DateRangePickerMonthCellStyle(
          todayCellDecoration: BoxDecoration(
            border: Border.all(color: Colors.blue),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        selectionTextStyle: const TextStyle(color: Colors.white),
        selectionColor: Colors.blue,
        rangeSelectionColor: Colors.blue.withOpacity(0.3),
        startRangeSelectionColor: Colors.blue,
        endRangeSelectionColor: Colors.blue,
        rangeTextStyle: const TextStyle(color: Colors.white),
        todayHighlightColor: Colors.blue,
      ),
    );
  }

  Widget _buildDateRangeSummary() {
    final now = DateTime.now();
    final daysFromStart = now.difference(_selectedRange.start).inDays;
    final daysFromEnd = now.difference(_selectedRange.end).inDays;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Range Summary:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          _buildSummaryRow(
            'Start Date',
            DateFormat('MMMM dd, yyyy').format(_selectedRange.start),
          ),
          _buildSummaryRow(
            'End Date',
            DateFormat('MMMM dd, yyyy').format(_selectedRange.end),
          ),
          _buildSummaryRow(
            'Total Days',
            '${_selectedRange.end.difference(_selectedRange.start).inDays + 1}',
          ),
          _buildSummaryRow('Days from Start', '$daysFromStart days ago'),
          _buildSummaryRow('Days from End', '$daysFromEnd days ago'),
          _buildSummaryRow(
            'Weekdays',
            _countWeekdays(_selectedRange).toString(),
          ),
          _buildSummaryRow(
            'Weekends',
            _countWeekends(_selectedRange).toString(),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  int _countWeekdays(DateTimeRange range) {
    int weekdays = 0;
    DateTime current = range.start;
    while (current.isBefore(range.end) || current.isAtSameMomentAs(range.end)) {
      if (current.weekday >= DateTime.monday &&
          current.weekday <= DateTime.friday) {
        weekdays++;
      }
      current = current.add(const Duration(days: 1));
    }
    return weekdays;
  }

  int _countWeekends(DateTimeRange range) {
    int weekends = 0;
    DateTime current = range.start;
    while (current.isBefore(range.end) || current.isAtSameMomentAs(range.end)) {
      if (current.weekday == DateTime.saturday ||
          current.weekday == DateTime.sunday) {
        weekends++;
      }
      current = current.add(const Duration(days: 1));
    }
    return weekends;
  }
}

// Preset Date Range Model
class PresetDateRange {
  final String label;
  final DateTimeRange range;

  const PresetDateRange(this.label, this.range);
}
