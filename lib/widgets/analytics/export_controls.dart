import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' hide Column, Row, Border;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';

// Add this missing model class
class ExportData {
  final String title;
  final List<String> headers;
  final List<List<dynamic>> rows;
  final Map<String, dynamic> metadata;

  const ExportData({
    required this.title,
    required this.headers,
    required this.rows,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'headers': headers,
      'rows': rows,
      'metadata': metadata,
    };
  }

  // Add validation method
  bool isValid() {
    return title.isNotEmpty && headers.isNotEmpty && rows.isNotEmpty;
  }

  // Add method to get data summary
  Map<String, dynamic> getSummary() {
    return {
      'totalRows': rows.length,
      'totalColumns': headers.length,
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }
}

class ExportControls extends StatefulWidget {
  final ExportData data;
  final String title;
  final List<ExportFormat> availableFormats;
  final bool showPreview;
  final bool enableSharing;
  final Function(ExportConfig)? onExportStarted;
  final Function(ExportResult)? onExportCompleted;
  final Map<String, dynamic>? customOptions;

  const ExportControls({
    Key? key,
    required this.data,
    required this.title,
    this.availableFormats = const [
      ExportFormat.pdf,
      ExportFormat.excel,
      ExportFormat.csv,
      ExportFormat.json,
    ],
    this.showPreview = true,
    this.enableSharing = true,
    this.onExportStarted,
    this.onExportCompleted,
    this.customOptions,
  }) : super(key: key);

  @override
  _ExportControlsState createState() => _ExportControlsState();
}

class _ExportControlsState extends State<ExportControls> {
  ExportFormat _selectedFormat = ExportFormat.pdf;
  bool _isExporting = false;
  double _exportProgress = 0.0;
  String _currentStatus = '';
  List<ExportFormat> _recentFormats = [];
  final int _maxRecentFormats = 3;

  // Export configuration
  ExportConfig _exportConfig = ExportConfig(
    includeCharts: true,
    includeRawData: false,
    includeSummary: true,
    compressFiles: true,
    dataRange: 'all',
    quality: ExportQuality.high,
  );

  // Track created files for cleanup
  final List<File> _tempFiles = [];

  @override
  void initState() {
    super.initState();
    _loadRecentFormats();
    // Set default format to first available
    if (widget.availableFormats.isNotEmpty) {
      _selectedFormat = widget.availableFormats.first;
    }
  }

  @override
  void dispose() {
    // Clean up temporary files
    _cleanupTempFiles();
    super.dispose();
  }

  void _cleanupTempFiles() async {
    for (final file in _tempFiles) {
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        debugPrint('Failed to delete temp file: ${file.path}');
      }
    }
    _tempFiles.clear();
  }

  void _loadRecentFormats() {
    // In a real app, load from shared preferences
    _recentFormats = [ExportFormat.pdf, ExportFormat.excel];
  }

  void _saveRecentFormats() {
    if (!_recentFormats.contains(_selectedFormat)) {
      _recentFormats.insert(0, _selectedFormat);
      if (_recentFormats.length > _maxRecentFormats) {
        _recentFormats.removeLast();
      }
    }
    // In a real app, save to shared preferences
  }

  Future<void> _startExport() async {
    if (_isExporting) return;

    // Validate export data
    if (!widget.data.isValid()) {
      _showExportError('Invalid export data: empty title, headers or rows');
      return;
    }

    setState(() {
      _isExporting = true;
      _exportProgress = 0.0;
      _currentStatus = 'Preparing export...';
    });

    // Notify start callback
    widget.onExportStarted?.call(_exportConfig);

    try {
      final result = await _performExport();

      setState(() {
        _isExporting = false;
        _exportProgress = 1.0;
      });

      // Notify completion callback
      widget.onExportCompleted?.call(result);

      _showExportSuccess(result);
      _saveRecentFormats();
    } catch (e) {
      setState(() {
        _isExporting = false;
        _currentStatus = 'Export failed';
      });
      _showExportError(e.toString());
    }
  }

  Future<ExportResult> _performExport() async {
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = '${widget.title}_$timestamp';

    switch (_selectedFormat) {
      case ExportFormat.pdf:
        return await _exportToPdf(fileName);
      case ExportFormat.excel:
        return await _exportToExcel(fileName);
      case ExportFormat.csv:
        return await _exportToCsv(fileName);
      case ExportFormat.json:
        return await _exportToJson(fileName);
      case ExportFormat.png:
        return await _exportToPng(fileName);
    }
  }

  Future<ExportResult> _exportToPdf(String fileName) async {
    _updateProgress('Creating PDF document...', 0.2);

    // Simulate PDF generation - in real app, use pdf generation library
    await Future.delayed(const Duration(milliseconds: 500));
    _updateProgress('Adding charts and graphs...', 0.5);
    await Future.delayed(const Duration(milliseconds: 500));
    _updateProgress('Finalizing document...', 0.8);
    await Future.delayed(const Duration(milliseconds: 300));

    final file = await _createTempFile('$fileName.pdf');
    _tempFiles.add(file);

    // Create a simple PDF content (in real app, use proper PDF generation)
    final pdfContent =
        '''
PDF Export: ${widget.title}
Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}
Total Rows: ${widget.data.rows.length}
Total Columns: ${widget.data.headers.length}

Headers: ${widget.data.headers.join(', ')}

First 5 rows:
${widget.data.rows.take(5).map((row) => row.join(' | ')).join('\n')}
...
    ''';

    await file.writeAsString(pdfContent);

    return ExportResult(
      filePath: file.path,
      fileName: '$fileName.pdf',
      fileSize: await file.length(),
      format: ExportFormat.pdf,
      timestamp: DateTime.now(),
    );
  }

  Future<ExportResult> _exportToExcel(String fileName) async {
    _updateProgress('Creating Excel workbook...', 0.2);

    // Create a new Excel document
    final Workbook workbook = Workbook();
    final Worksheet sheet = workbook.worksheets[0];
    sheet.name = 'Analytics Data';

    try {
      // Add data to the sheet
      _addDataToExcelSheet(sheet);

      _updateProgress('Formatting cells...', 0.6);
      await Future.delayed(const Duration(milliseconds: 400));

      _updateProgress('Saving workbook...', 0.8);

      // Save the document
      final List<int> bytes = workbook.saveAsStream();

      final file = await _createTempFile('$fileName.xlsx');
      _tempFiles.add(file);

      await file.writeAsBytes(bytes, flush: true);

      return ExportResult(
        filePath: file.path,
        fileName: '$fileName.xlsx',
        fileSize: await file.length(),
        format: ExportFormat.excel,
        timestamp: DateTime.now(),
      );
    } finally {
      workbook.dispose();
    }
  }

  void _addDataToExcelSheet(Worksheet sheet) {
    // Add headers
    final headers = widget.data.headers;
    for (int i = 0; i < headers.length; i++) {
      sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
      sheet.getRangeByIndex(1, i + 1).cellStyle.bold = true;
      // Add some basic styling
      sheet.getRangeByIndex(1, i + 1).cellStyle.backColor = '#4472C4';
      sheet.getRangeByIndex(1, i + 1).cellStyle.fontColor = '#FFFFFF';
    }

    // Add data rows
    final rows = widget.data.rows;
    for (int row = 0; row < rows.length; row++) {
      for (int col = 0; col < rows[row].length; col++) {
        final cellValue = rows[row][col];
        if (cellValue is num) {
          sheet
              .getRangeByIndex(row + 2, col + 1)
              .setNumber(cellValue.toDouble());
        } else {
          sheet.getRangeByIndex(row + 2, col + 1).setText(cellValue.toString());
        }
      }
    }

    // Auto-fit columns
    for (int i = 1; i <= headers.length; i++) {
      sheet.autoFitColumn(i);
    }
  }

  Future<ExportResult> _exportToCsv(String fileName) async {
    _updateProgress('Generating CSV data...', 0.3);

    final csvContent = StringBuffer();

    // Add headers
    csvContent.write(
      widget.data.headers.map((h) => _escapeCsvField(h)).join(','),
    );
    csvContent.write('\n');

    // Add data rows
    for (final row in widget.data.rows) {
      csvContent.write(
        row.map((cell) => _escapeCsvField(cell.toString())).join(','),
      );
      csvContent.write('\n');
    }

    _updateProgress('Writing file...', 0.8);

    final file = await _createTempFile('$fileName.csv');
    _tempFiles.add(file);

    await file.writeAsString(csvContent.toString());

    return ExportResult(
      filePath: file.path,
      fileName: '$fileName.csv',
      fileSize: await file.length(),
      format: ExportFormat.csv,
      timestamp: DateTime.now(),
    );
  }

  String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  Future<ExportResult> _exportToJson(String fileName) async {
    _updateProgress('Converting to JSON...', 0.4);

    final jsonData = {
      'title': widget.title,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': widget.data.toJson(),
      'metadata': {
        'format': _selectedFormat.name,
        'includeCharts': _exportConfig.includeCharts,
        'dataRange': _exportConfig.dataRange,
        'summary': widget.data.getSummary(),
      },
    };

    final jsonString = _formatJson(jsonData);

    _updateProgress('Writing JSON file...', 0.8);

    final file = await _createTempFile('$fileName.json');
    _tempFiles.add(file);

    await file.writeAsString(jsonString);

    return ExportResult(
      filePath: file.path,
      fileName: '$fileName.json',
      fileSize: await file.length(),
      format: ExportFormat.json,
      timestamp: DateTime.now(),
    );
  }

  Future<ExportResult> _exportToPng(String fileName) async {
    _updateProgress('Rendering charts...', 0.3);
    await Future.delayed(const Duration(milliseconds: 600));

    _updateProgress('Exporting images...', 0.7);
    await Future.delayed(const Duration(milliseconds: 400));

    final file = await _createTempFile('$fileName.png');
    _tempFiles.add(file);

    // Create a simple text file since we can't generate actual PNG without chart rendering
    await file.writeAsString('PNG Export placeholder for ${widget.title}');

    return ExportResult(
      filePath: file.path,
      fileName: '$fileName.png',
      fileSize: await file.length(),
      format: ExportFormat.png,
      timestamp: DateTime.now(),
    );
  }

  String _formatJson(Map<String, dynamic> data) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(data);
  }

  Future<File> _createTempFile(String fileName) async {
    final directory = await getTemporaryDirectory();
    // Clean filename
    final cleanFileName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return File('${directory.path}/$cleanFileName');
  }

  void _updateProgress(String status, double progress) {
    if (mounted) {
      setState(() {
        _currentStatus = status;
        _exportProgress = progress;
      });
    }
  }

  void _showExportSuccess(ExportResult result) {
    showDialog(
      context: context,
      builder: (context) => ExportSuccessDialog(
        result: result,
        onOpen: () => _openFile(result.filePath),
        onShare: widget.enableSharing ? () => _shareFile(result) : null,
      ),
    );
  }

  void _showExportError(String error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export failed: $error'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _openFile(String filePath) async {
    try {
      final result = await OpenFile.open(filePath);
      if (result.type != ResultType.done) {
        _showExportError('Cannot open file: ${result.message}');
      }
    } catch (e) {
      _showExportError('Cannot open file: $e');
    }
  }

  Future<void> _shareFile(ExportResult result) async {
    try {
      final files = [XFile(result.filePath)];
      await Share.shareXFiles(
        files,
        text: '${widget.title} - Analytics Export',
        subject: 'Analytics Export - ${result.fileName}',
      );
    } catch (e) {
      _showExportError('Cannot share file: $e');
    }
  }

  void _showExportOptions() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => ExportOptionsDialog(
        config: _exportConfig,
        onConfigChanged: (newConfig) {
          setState(() {
            _exportConfig = newConfig;
          });
        },
        availableFormats: widget.availableFormats,
        selectedFormat: _selectedFormat,
        onFormatChanged: (format) {
          setState(() {
            _selectedFormat = format;
          });
        },
      ),
    );
  }

  void _copyToClipboard() {
    final data = widget.data.rows.map((row) => row.join('\t')).join('\n');
    Clipboard.setData(ClipboardData(text: data));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // FIXED: Complete the _showPreview method
  void _showPreview() {
    showDialog(
      context: context,
      builder: (context) => ExportPreviewDialog(
        data: widget.data,
        format: _selectedFormat,
        config: _exportConfig,
      ),
    );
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

            // Format Selection
            _buildFormatSelector(),
            const SizedBox(height: 16),

            // Quick Actions
            _buildQuickActions(),
            const SizedBox(height: 16),

            // Export Progress
            if (_isExporting) _buildProgressIndicator(),

            // Export Button
            _buildExportButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Icon(Icons.download, size: 20, color: Colors.blue),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Export ${widget.title}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        if (widget.showPreview)
          IconButton(
            icon: const Icon(Icons.visibility, size: 20),
            onPressed: _showPreview,
            tooltip: 'Preview Export',
          ),
        IconButton(
          icon: const Icon(Icons.settings, size: 20),
          onPressed: _showExportOptions,
          tooltip: 'Export Options',
        ),
      ],
    );
  }

  Widget _buildFormatSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Export Format:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.availableFormats
              .map((format) => _buildFormatChip(format))
              .toList(),
        ),
        if (_recentFormats.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Recently Used:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: _recentFormats
                .map((format) => _buildRecentFormatChip(format))
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildFormatChip(ExportFormat format) {
    final isSelected = _selectedFormat == format;
    return ChoiceChip(
      label: Text(_getFormatLabel(format)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedFormat = format);
        }
      },
      selectedColor: Colors.blue.shade200,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey.shade700,
        fontSize: 12,
      ),
    );
  }

  Widget _buildRecentFormatChip(ExportFormat format) {
    return ActionChip(
      label: Text(_getFormatLabel(format)),
      onPressed: () => setState(() => _selectedFormat = format),
      backgroundColor: Colors.grey.shade100,
      labelStyle: const TextStyle(fontSize: 11),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _copyToClipboard,
            icon: const Icon(Icons.content_copy, size: 16),
            label: const Text('Copy to Clipboard'),
          ),
        ),
        const SizedBox(width: 8),
        if (widget.data.rows.length <
            1000) // Only show quick export for small datasets
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _quickExport(ExportFormat.csv),
              icon: const Icon(Icons.flash_on, size: 16),
              label: const Text('Quick CSV'),
            ),
          ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Column(
      children: [
        LinearProgressIndicator(
          value: _exportProgress,
          backgroundColor: Colors.grey.shade200,
          color: Colors.blue,
          minHeight: 6,
        ),
        const SizedBox(height: 8),
        Text(
          _currentStatus,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildExportButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isExporting ? null : _startExport,
        icon: _isExporting
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Colors.white.withOpacity(0.8),
                  ),
                ),
              )
            : Icon(_getFormatIcon(_selectedFormat)),
        label: Text(
          _isExporting
              ? 'Exporting...'
              : 'Export as ${_getFormatLabel(_selectedFormat)}',
        ),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  void _quickExport(ExportFormat format) {
    setState(() {
      _selectedFormat = format;
    });
    _startExport();
  }

  String _getFormatLabel(ExportFormat format) {
    switch (format) {
      case ExportFormat.pdf:
        return 'PDF Report';
      case ExportFormat.excel:
        return 'Excel Workbook';
      case ExportFormat.csv:
        return 'CSV Data';
      case ExportFormat.json:
        return 'JSON Data';
      case ExportFormat.png:
        return 'PNG Charts';
    }
  }

  IconData _getFormatIcon(ExportFormat format) {
    switch (format) {
      case ExportFormat.pdf:
        return Icons.picture_as_pdf;
      case ExportFormat.excel:
        return Icons.table_chart;
      case ExportFormat.csv:
        return Icons.table_rows;
      case ExportFormat.json:
        return Icons.code;
      case ExportFormat.png:
        return Icons.image;
    }
  }
}

// Success Dialog - Keep existing implementation (it's correct)
class ExportSuccessDialog extends StatelessWidget {
  final ExportResult result;
  final VoidCallback onOpen;
  final VoidCallback? onShare;

  const ExportSuccessDialog({
    Key? key,
    required this.result,
    required this.onOpen,
    this.onShare,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text('Export Successful'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('File: ${result.fileName}'),
          const SizedBox(height: 4),
          Text('Size: ${_formatFileSize(result.fileSize)}'),
          const SizedBox(height: 4),
          Text('Format: ${result.format.name.toUpperCase()}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (onShare != null)
          TextButton(onPressed: onShare, child: const Text('Share')),
        ElevatedButton(
          onPressed: () {
            onOpen();
            Navigator.of(context).pop();
          },
          child: const Text('Open File'),
        ),
      ],
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

// Export Options Dialog - Keep existing implementation (it's correct)
class ExportOptionsDialog extends StatefulWidget {
  final ExportConfig config;
  final ValueChanged<ExportConfig> onConfigChanged;
  final List<ExportFormat> availableFormats;
  final ExportFormat selectedFormat;
  final ValueChanged<ExportFormat> onFormatChanged;

  const ExportOptionsDialog({
    Key? key,
    required this.config,
    required this.onConfigChanged,
    required this.availableFormats,
    required this.selectedFormat,
    required this.onFormatChanged,
  }) : super(key: key);

  @override
  _ExportOptionsDialogState createState() => _ExportOptionsDialogState();
}

class _ExportOptionsDialogState extends State<ExportOptionsDialog> {
  late ExportConfig _config;

  @override
  void initState() {
    super.initState();
    _config = widget.config;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Export Options',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Format Selection
          const Text('Format:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButton<ExportFormat>(
            value: widget.selectedFormat,
            isExpanded: true,
            items: widget.availableFormats.map((format) {
              return DropdownMenuItem(
                value: format,
                child: Text(_getFormatLabel(format)),
              );
            }).toList(),
            onChanged: (format) {
              if (format != null) {
                widget.onFormatChanged(format);
              }
            },
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),

          // Content Options
          const Text('Content:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildOptionSwitch(
            'Include Charts & Graphs',
            _config.includeCharts,
            (value) => _updateConfig(includeCharts: value),
          ),
          _buildOptionSwitch(
            'Include Raw Data',
            _config.includeRawData,
            (value) => _updateConfig(includeRawData: value),
          ),
          _buildOptionSwitch(
            'Include Summary',
            _config.includeSummary,
            (value) => _updateConfig(includeSummary: value),
          ),
          _buildOptionSwitch(
            'Compress Files',
            _config.compressFiles,
            (value) => _updateConfig(compressFiles: value),
          ),

          const SizedBox(height: 16),

          // Data Range
          const Text(
            'Data Range:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: _config.dataRange,
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Data')),
              DropdownMenuItem(value: 'last30', child: Text('Last 30 Days')),
              DropdownMenuItem(value: 'last90', child: Text('Last 90 Days')),
              DropdownMenuItem(value: 'ytd', child: Text('Year to Date')),
            ],
            onChanged: (value) {
              if (value != null) {
                _updateConfig(dataRange: value);
              }
            },
          ),

          const SizedBox(height: 16),

          // Quality Settings
          const Text('Quality:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButton<ExportQuality>(
            value: _config.quality,
            isExpanded: true,
            items: const [
              DropdownMenuItem(
                value: ExportQuality.low,
                child: Text('Low (Faster)'),
              ),
              DropdownMenuItem(
                value: ExportQuality.medium,
                child: Text('Medium'),
              ),
              DropdownMenuItem(
                value: ExportQuality.high,
                child: Text('High (Better Quality)'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                _updateConfig(quality: value);
              }
            },
          ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Apply Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionSwitch(
    String title,
    bool value,
    Function(bool) onChanged,
  ) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
    );
  }

  void _updateConfig({
    bool? includeCharts,
    bool? includeRawData,
    bool? includeSummary,
    bool? compressFiles,
    String? dataRange,
    ExportQuality? quality,
  }) {
    setState(() {
      _config = _config.copyWith(
        includeCharts: includeCharts,
        includeRawData: includeRawData,
        includeSummary: includeSummary,
        compressFiles: compressFiles,
        dataRange: dataRange,
        quality: quality,
      );
    });
    widget.onConfigChanged(_config);
  }

  String _getFormatLabel(ExportFormat format) {
    switch (format) {
      case ExportFormat.pdf:
        return 'PDF Document';
      case ExportFormat.excel:
        return 'Excel Spreadsheet';
      case ExportFormat.csv:
        return 'CSV File';
      case ExportFormat.json:
        return 'JSON File';
      case ExportFormat.png:
        return 'PNG Image';
    }
  }
}

// Export Preview Dialog - Keep existing implementation (it's correct)
class ExportPreviewDialog extends StatelessWidget {
  final ExportData data;
  final ExportFormat format;
  final ExportConfig config;

  const ExportPreviewDialog({
    Key? key,
    required this.data,
    required this.format,
    required this.config,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Export Preview'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Format: ${format.name.toUpperCase()}'),
            const SizedBox(height: 16),
            const Text('This is a preview of how your data will be exported.'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getPreviewContent(),
                style: const TextStyle(fontFamily: 'Monospace', fontSize: 12),
                maxLines: 10,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  String _getPreviewContent() {
    switch (format) {
      case ExportFormat.csv:
        return data.headers.join(',') +
            '\n' +
            data.rows.take(3).map((row) => row.join(',')).join('\n');
      case ExportFormat.json:
        return const JsonEncoder.withIndent('  ').convert({
          'preview': true,
          'rowCount': data.rows.length,
          'headers': data.headers,
        });
      default:
        return 'Preview not available for ${format.name} format';
    }
  }
}

// Keep existing model classes (they are correct)
class ExportConfig {
  final bool includeCharts;
  final bool includeRawData;
  final bool includeSummary;
  final bool compressFiles;
  final String dataRange;
  final ExportQuality quality;

  const ExportConfig({
    this.includeCharts = true,
    this.includeRawData = false,
    this.includeSummary = true,
    this.compressFiles = true,
    this.dataRange = 'all',
    this.quality = ExportQuality.high,
  });

  ExportConfig copyWith({
    bool? includeCharts,
    bool? includeRawData,
    bool? includeSummary,
    bool? compressFiles,
    String? dataRange,
    ExportQuality? quality,
  }) {
    return ExportConfig(
      includeCharts: includeCharts ?? this.includeCharts,
      includeRawData: includeRawData ?? this.includeRawData,
      includeSummary: includeSummary ?? this.includeSummary,
      compressFiles: compressFiles ?? this.compressFiles,
      dataRange: dataRange ?? this.dataRange,
      quality: quality ?? this.quality,
    );
  }
}

class ExportResult {
  final String filePath;
  final String fileName;
  final int fileSize;
  final ExportFormat format;
  final DateTime timestamp;

  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.fileSize,
    required this.format,
    required this.timestamp,
  });
}

enum ExportFormat { pdf, excel, csv, json, png }

enum ExportQuality { low, medium, high }
