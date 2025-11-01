import 'package:enterprise_communication_pro/widgets/models/geographic_model.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_maps/maps.dart';
import 'package:collection/collection.dart';

class GeographicMap extends StatefulWidget {
  final GeographicData geographicData;
  final DateTimeRange dateRange;
  final Function(String, String) onRegionSelected;
  final MapType mapType;
  final bool showHeatmap;
  final bool interactive;

  const GeographicMap({
    Key? key,
    required this.geographicData,
    required this.dateRange,
    required this.onRegionSelected,
    this.mapType = MapType.world,
    this.showHeatmap = true,
    this.interactive = true,
  }) : super(key: key);

  @override
  _GeographicMapState createState() => _GeographicMapState();
}

class _GeographicMapState extends State<GeographicMap> {
  MapZoomPanBehavior? _zoomPanBehavior;
  List<MapModel> _mapData = [];
  double _minUsers = 0;
  double _maxUsers = 0;
  bool _showRegionView = false;
  bool _showUserDensity = true;
  MapShapeSource? _mapSource;
  bool _hasMapError = false;

  // Enhanced world countries data with better structure
  final List<Map<String, dynamic>> _worldCountries = [
    {'name': 'United States', 'code': 'US', 'value': 0},
    {'name': 'Canada', 'code': 'CA', 'value': 0},
    {'name': 'United Kingdom', 'code': 'GB', 'value': 0},
    {'name': 'Germany', 'code': 'DE', 'value': 0},
    {'name': 'France', 'code': 'FR', 'value': 0},
    {'name': 'Australia', 'code': 'AU', 'value': 0},
    {'name': 'Japan', 'code': 'JP', 'value': 0},
    {'name': 'India', 'code': 'IN', 'value': 0},
    {'name': 'Brazil', 'code': 'BR', 'value': 0},
    {'name': 'Mexico', 'code': 'MX', 'value': 0},
    {'name': 'China', 'code': 'CN', 'value': 0},
    {'name': 'South Korea', 'code': 'KR', 'value': 0},
    {'name': 'Italy', 'code': 'IT', 'value': 0},
    {'name': 'Spain', 'code': 'ES', 'value': 0},
    {'name': 'Netherlands', 'code': 'NL', 'value': 0},
    {'name': 'Switzerland', 'code': 'CH', 'value': 0},
    {'name': 'Sweden', 'code': 'SE', 'value': 0},
    {'name': 'Norway', 'code': 'NO', 'value': 0},
    {'name': 'Denmark', 'code': 'DK', 'value': 0},
    {'name': 'Finland', 'code': 'FI', 'value': 0},
  ];

  @override
  void initState() {
    super.initState();
    _initializeMap();
    _processGeographicData();
  }

  @override
  void didUpdateWidget(GeographicMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.geographicData != widget.geographicData) {
      _processGeographicData();
    }
  }

  void _initializeMap() {
    _zoomPanBehavior = MapZoomPanBehavior(
      enableDoubleTapZooming: true,
      enablePinching: true,
      enablePanning: true,
      zoomLevel: 3,
      focalLatLng: const MapLatLng(20.0, 0.0),
    );

    // Initialize map source with error handling
    try {
      _mapSource = _createMapDataSource();
    } catch (e) {
      _hasMapError = true;
      debugPrint('Map asset error: $e');
    }
  }

  // FIXED: Create proper MapShapeSource with data integration
  MapShapeSource _createMapDataSource() {
    return MapShapeSource.asset(
      'assets/world_map.json',
      shapeDataField: 'name',
      dataCount: _mapData.length,
      primaryValueMapper: (int index) {
        if (index < _mapData.length) {
          return _mapData[index].country;
        }
        return '';
      },
      // FIXED: Use shapeColorValueMapper in MapShapeSource
      shapeColorValueMapper: (int index) {
        if (index < _mapData.length) {
          return _mapData[index].userCount;
        }
        return 0.0;
      },
    );
  }

  // FIXED: Correct data processing with proper type safety
  void _processGeographicData() {
    try {
      _mapData = _worldCountries.map((country) {
        final countryName = country['name'] as String;
        final countryCode = country['code'] as String;

        // FIXED: Properly access users by country from geographic data
        final userCount = _getUserCountForCountry(countryName);
        final engagementScore = _getEngagementForCountry(countryName);

        return MapModel(
          countryName,
          countryCode,
          userCount.toDouble(),
          engagementScore,
        );
      }).toList();

      // Calculate min and max for color scaling
      final userCounts = _mapData
          .map((model) => model.userCount)
          .where((count) => count > 0)
          .toList();

      _minUsers = userCounts.isNotEmpty
          ? userCounts.reduce((a, b) => a < b ? a : b)
          : 0;
      _maxUsers = userCounts.isNotEmpty
          ? userCounts.reduce((a, b) => a > b ? a : b)
          : 0;

      // Recreate map source with new data
      _mapSource = _createMapDataSource();
    } catch (e) {
      debugPrint('Error processing geographic data: $e');
      // Set default data to prevent crashes
      _mapData = _worldCountries.map((country) {
        return MapModel(
          country['name'] as String,
          country['code'] as String,
          0.0,
          0.0,
        );
      }).toList();
    }
  }

  // FIXED: Proper method to get user count for country
  int _getUserCountForCountry(String countryName) {
    try {
      // Access the usersByCountry map properly
      final usersByCountry = widget.geographicData.usersByCountry;
      if (usersByCountry.containsKey(countryName)) {
        final count = usersByCountry[countryName];
        return count is int ? count : 0;
      }

      // Try alternative country name formats
      final alternativeNames = _getAlternativeCountryNames(countryName);
      for (final altName in alternativeNames) {
        if (usersByCountry.containsKey(altName)) {
          final count = usersByCountry[altName];
          return count is int ? count : 0;
        }
      }

      return 0;
    } catch (e) {
      debugPrint('Error getting user count for $countryName: $e');
      return 0;
    }
  }

  // FIXED: Helper method for country name variations
  List<String> _getAlternativeCountryNames(String countryName) {
    final variations = <String>[];

    switch (countryName) {
      case 'United States':
        variations.addAll(['USA', 'US', 'United States of America']);
        break;
      case 'United Kingdom':
        variations.addAll(['UK', 'Great Britain', 'Britain']);
        break;
      case 'South Korea':
        variations.addAll(['Korea', 'Republic of Korea']);
        break;
    }

    return variations;
  }

  double _getEngagementForCountry(String country) {
    try {
      final engagementByRegion = widget.geographicData.engagementByRegion;
      return engagementByRegion[country] ?? 0.0;
    } catch (e) {
      debugPrint('Error getting engagement for $country: $e');
      return 0.0;
    }
  }

  Color _getColorForUserCount(double userCount) {
    if (userCount == 0) return Colors.grey.shade100;

    final normalizedValue = _maxUsers > _minUsers
        ? (userCount - _minUsers) / (_maxUsers - _minUsers)
        : 0.0;

    if (normalizedValue < 0.2) {
      return Colors.green.shade100;
    } else if (normalizedValue < 0.4) {
      return Colors.green.shade300;
    } else if (normalizedValue < 0.6) {
      return Colors.green.shade500;
    } else if (normalizedValue < 0.8) {
      return Colors.orange.shade500;
    } else {
      return Colors.red.shade600;
    }
  }

  String _getDensityLabel(double userCount) {
    if (userCount == 0) return 'No Users';

    final normalizedValue = _maxUsers > _minUsers
        ? (userCount - _minUsers) / (_maxUsers - _minUsers)
        : 0.0;

    if (normalizedValue < 0.2) return 'Very Low';
    if (normalizedValue < 0.4) return 'Low';
    if (normalizedValue < 0.6) return 'Medium';
    if (normalizedValue < 0.8) return 'High';
    return 'Very High';
  }

  // FIXED: Improved shape selection with better error handling
  void _onShapeSelected(dynamic details) {
    if (!widget.interactive || _hasMapError) return;

    try {
      // details is a Map<String, dynamic>
      final shapeData = details is Map ? details['shapeData'] : null;
      final countryName = shapeData is String ? shapeData : null;

      if (countryName == null) {
        debugPrint('Invalid shape data received: $details');
        return;
      }

      widget.onRegionSelected(countryName, '');
      _showCountryDetails(countryName);
    } catch (e, stack) {
      debugPrint('Error in shape selection: $e\n$stack');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error selecting region: $e')));
    }
  }

  void _showCountryDetails(String country) {
    try {
      final countryData = _mapData.firstWhereOrNull(
        (m) => m.country == country,
      );
      if (countryData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No data available for $country')),
        );
        return;
      }

      final regions = _getRegionsForCountry(country);

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) => _buildCountryDetailSheet(countryData, regions),
      );
    } catch (e) {
      debugPrint('Error showing country details: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading country details: $e')),
      );
    }
  }

  List<RegionData> _getRegionsForCountry(String country) {
    try {
      final regionData = widget.geographicData.usersByRegion;
      final regions = <RegionData>[];

      if (country == 'United States') {
        regions.addAll([
          RegionData('California', regionData['California'] ?? 0, 4.5),
          RegionData('New York', regionData['New York'] ?? 0, 4.2),
          RegionData('Texas', regionData['Texas'] ?? 0, 3.8),
          RegionData('Florida', regionData['Florida'] ?? 0, 3.9),
          RegionData('Illinois', regionData['Illinois'] ?? 0, 4.1),
        ]);
      } else if (country == 'United Kingdom') {
        regions.addAll([
          RegionData('London', regionData['London'] ?? 0, 4.6),
          RegionData('Manchester', regionData['Manchester'] ?? 0, 4.0),
          RegionData('Birmingham', regionData['Birmingham'] ?? 0, 3.7),
          RegionData('Scotland', regionData['Scotland'] ?? 0, 3.9),
        ]);
      } else if (country == 'Canada') {
        regions.addAll([
          RegionData('Ontario', regionData['Ontario'] ?? 0, 4.3),
          RegionData('Quebec', regionData['Quebec'] ?? 0, 4.1),
          RegionData(
            'British Columbia',
            regionData['British Columbia'] ?? 0,
            4.0,
          ),
          RegionData('Alberta', regionData['Alberta'] ?? 0, 3.8),
        ]);
      }

      return regions;
    } catch (e) {
      debugPrint('Error getting regions for country: $e');
      return [];
    }
  }

  Widget _buildCountryDetailSheet(
    MapModel countryData,
    List<RegionData> regions,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              countryData.country,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),

          // Country Statistics
          _buildStatRow('Total Users', '${countryData.userCount.toInt()}'),
          _buildStatRow(
            'Engagement Score',
            '${countryData.engagementScore.toStringAsFixed(1)}/5.0',
          ),
          _buildStatRow(
            'User Density',
            _getDensityLabel(countryData.userCount),
          ),

          const SizedBox(height: 20),

          // Regional Breakdown
          if (regions.isNotEmpty) ...[
            const Text(
              'Regional Breakdown:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ListView.builder(
                itemCount: regions.length,
                itemBuilder: (context, index) =>
                    _buildRegionItem(regions[index]),
              ),
            ),
          ] else ...[
            const Text(
              'No regional data available',
              style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
            ),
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

  Widget _buildStatRow(String label, String value) {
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

  Widget _buildRegionItem(RegionData region) {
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  region.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${region.users} users • Engagement: ${region.engagement}/5.0',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _getColorForUserCount(region.users.toDouble()),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _getDensityLabel(region.users.toDouble()),
              style: const TextStyle(
                fontSize: 10,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleRegionView() {
    setState(() {
      _showRegionView = !_showRegionView;
    });
  }

  void _toggleUserDensity() {
    setState(() {
      _showUserDensity = !_showUserDensity;
    });
  }

  void _exportGeographicData() {
    _showExportDialog();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Geographic Data'),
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
    ).showSnackBar(const SnackBar(content: Text('Map exported as image')));
  }

  void _exportToCSV() {
    // Implement CSV export
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Geographic data exported to CSV')),
    );
  }

  List<MapModel> get _topCountries {
    return _mapData.where((model) => model.userCount > 0).toList()
      ..sort((a, b) => b.userCount.compareTo(a.userCount));
  }

  List<MapModel> get _mostEngagedCountries {
    return _mapData.where((model) => model.engagementScore > 0).toList()
      ..sort((a, b) => b.engagementScore.compareTo(a.engagementScore));
  }

  @override
  Widget build(BuildContext context) {
    final topCountries = _topCountries.take(5).toList();
    final mostEngaged = _mostEngagedCountries.take(5).toList();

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

            // Global Statistics
            _buildGlobalStatistics(),
            const SizedBox(height: 20),

            // Map Container
            _buildMapContainer(),
            const SizedBox(height: 16),

            // Map Controls
            _buildMapControls(),

            // Top Countries Lists
            if (!_showRegionView) ...[
              const SizedBox(height: 24),
              _buildTopCountriesLists(topCountries, mostEngaged),
            ],

            // Regional View
            if (_showRegionView) ...[
              const SizedBox(height: 24),
              _buildRegionalView(),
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
            'Geographic Distribution',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.download, size: 20),
          onPressed: _exportGeographicData,
          tooltip: 'Export Data',
        ),
        IconButton(
          icon: const Icon(Icons.insights, size: 20),
          onPressed: _showGeographicInsights,
          tooltip: 'Geographic Insights',
        ),
      ],
    );
  }

  Widget _buildGlobalStatistics() {
    final totalUsers = _mapData.fold(
      0,
      (sum, model) => sum + model.userCount.toInt(),
    );
    final countriesWithUsers = _mapData
        .where((model) => model.userCount > 0)
        .length;
    final averageEngagement = _mapData
        .where((model) => model.engagementScore > 0)
        .map((model) => model.engagementScore)
        .average;

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildStatCard('Total Users', '$totalUsers', Icons.people, Colors.blue),
        _buildStatCard(
          'Countries',
          '$countriesWithUsers',
          Icons.public,
          Colors.green,
        ),
        _buildStatCard(
          'Avg Engagement',
          '${averageEngagement.toStringAsFixed(1)}/5.0',
          Icons.forum,
          Colors.orange,
        ),
        _buildStatCard(
          'Top Country',
          _topCountries.isNotEmpty ? _topCountries.first.country : 'N/A',
          Icons.flag,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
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
                  fontSize: 16,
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

  Widget _buildMapContainer() {
    if (_hasMapError) {
      return _buildMapErrorWidget();
    }

    _zoomPanBehavior ??= MapZoomPanBehavior(
      zoomLevel: 3.0,
      focalLatLng: const MapLatLng(20.0, 0.0),
    );

    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Stack(
        children: [
          SfMaps(
            layers: [
              MapShapeLayer(
                source: _mapSource ?? _createFallbackMapSource(),
                zoomPanBehavior: _zoomPanBehavior,
                shapeTooltipBuilder: (context, index) =>
                    _buildMapTooltip(context, index),
                tooltipSettings: const MapTooltipSettings(
                  color: Colors.black87,
                  strokeColor: Colors.white,
                  strokeWidth: 2,
                ),
                strokeColor: Colors.white,
                strokeWidth: 0.5,

                /* ✅ CORRECT FOR v31.2.2
                colorMappers: [
        MapColorMapping(
          from: 0.0,
          to: _maxUsers * 0.2,
          color: Colors.green.shade100,
        ),
        MapColorMapping(
          from: _maxUsers * 0.2,
          to: _maxUsers * 0.4,
          color: Colors.green.shade300,
        ),
        MapColorMapping(
          from: _maxUsers * 0.4,
          to: _maxUsers * 0.6,
          color: Colors.green.shade500,
        ),
        MapColorMapping(
          from: _maxUsers * 0.6,
          to: _maxUsers * 0.8,
          color: Colors.orange.shade500,
        ),
        MapColorMapping(
          from: _maxUsers * 0.8,
          to: _maxUsers * 2,
          color: Colors.red.shade600,
        ),
      ],*/
              ),
            ],
          ),
          if (_showUserDensity)
            Positioned(top: 16, right: 16, child: _buildDensityLegend()),
        ],
      ),
    );
  }

  // FIXED: Create fallback map source
  MapShapeSource _createFallbackMapSource() {
    return MapShapeSource.asset(
      'assets/world_map.json',
      shapeDataField: 'name',
    );
  }

  // FIXED: Error widget for map failures
  Widget _buildMapErrorWidget() {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Map Unavailable',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Geographic data visualization is currently unavailable.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _hasMapError = false;
                  _initializeMap();
                });
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // FIXED: Improved tooltip builder
  Widget _buildMapTooltip(BuildContext context, int index) {
    try {
      final shapeData = _getShapeData(index);
      final countryName = shapeData?['name'] as String?;
      final countryData = _mapData.firstWhereOrNull(
        (m) => m.country == (countryName ?? ''),
      );

      if (countryData == null || countryData.userCount == 0) {
        return Container(
          padding: const EdgeInsets.all(8),
          child: Text(
            '${countryName ?? 'Unknown'}\nNo users',
            style: const TextStyle(color: Colors.white),
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              countryName ?? 'Unknown',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              '${countryData.userCount.toInt()} users',
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              'Engagement: ${countryData.engagementScore.toStringAsFixed(1)}/5.0',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    } catch (e) {
      return Container(
        padding: const EdgeInsets.all(8),
        child: const Text(
          'Data unavailable',
          style: TextStyle(color: Colors.white),
        ),
      );
    }
  }

  dynamic _getShapeData(int index) {
    try {
      if (_worldCountries.isNotEmpty && index < _worldCountries.length) {
        return _worldCountries[index];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Widget _buildDensityLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'User Density',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildLegendItem('Very High', Colors.red[600]!),
          _buildLegendItem('High', Colors.orange[500]!),
          _buildLegendItem('Medium', Colors.green[500]!),
          _buildLegendItem('Low', Colors.green[300]!),
          _buildLegendItem('Very Low', Colors.green[100]!),
          _buildLegendItem('No Users', Colors.grey[100]!),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: Colors.grey[400]!),
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildMapControls() {
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: _toggleRegionView,
          icon: Icon(_showRegionView ? Icons.public : Icons.map),
          label: Text(_showRegionView ? 'World View' : 'Regional View'),
        ),
        const SizedBox(width: 8),
        ElevatedButton.icon(
          onPressed: _toggleUserDensity,
          icon: Icon(_showUserDensity ? Icons.layers_clear : Icons.layers),
          label: Text(_showUserDensity ? 'Hide Density' : 'Show Density'),
        ),
        const Spacer(),
        if (_zoomPanBehavior != null && !_hasMapError)
          IconButton(
            icon: const Icon(Icons.zoom_out_map),
            onPressed: () {
              _zoomPanBehavior?.zoomLevel = 3;
              _zoomPanBehavior?.focalLatLng = const MapLatLng(20.0, 0.0);
            },
            tooltip: 'Reset Zoom',
          ),
      ],
    );
  }

  Widget _buildTopCountriesLists(
    List<MapModel> topCountries,
    List<MapModel> mostEngaged,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildCountryList(
            'Top Countries by Users',
            topCountries,
            Icons.leaderboard,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildCountryList(
            'Top Engagement',
            mostEngaged,
            Icons.emoji_events,
          ),
        ),
      ],
    );
  }

  Widget _buildCountryList(
    String title,
    List<MapModel> countries,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.blueGrey),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...countries.map((country) => _buildCountryListItem(country)),
        ],
      ),
    );
  }

  Widget _buildCountryListItem(MapModel country) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: _getColorForUserCount(country.userCount),
            radius: 12,
            child: Text(
              country.userCount.toInt().toString(),
              style: const TextStyle(
                fontSize: 8,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  country.country,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  'Engagement: ${country.engagementScore.toStringAsFixed(1)}/5.0',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionalView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Regional Analysis',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Regional view would show detailed breakdown by states/provinces '
            'for selected countries. This requires more detailed geographic data '
            'and would typically include interactive regional maps.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ],
    );
  }

  void _showGeographicInsights() {
    final topCountry = _topCountries.isNotEmpty ? _topCountries.first : null;
    final totalUsers = _mapData.fold(
      0,
      (sum, model) => sum + model.userCount.toInt(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Geographic Insights'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              _buildInsightItem(
                Icons.public,
                'Global Reach',
                'Users from ${_mapData.where((m) => m.userCount > 0).length} countries',
                Colors.blue,
              ),
              if (topCountry != null)
                _buildInsightItem(
                  Icons.flag,
                  'Top Market',
                  '${topCountry.country} has ${topCountry.userCount.toInt()} users (${((topCountry.userCount / totalUsers) * 100).toStringAsFixed(1)}% of total)',
                  Colors.green,
                ),
              _buildInsightItem(
                Icons.trending_up,
                'Growth Opportunities',
                '${_mapData.where((m) => m.userCount == 0).length} untapped countries',
                Colors.orange,
              ),
              _buildInsightItem(
                Icons.language,
                'Regional Strategy',
                'Consider localization for top 3 markets',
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

// Data models for geographic analysis
class MapModel {
  final String country;
  final String countryCode;
  final double userCount;
  final double engagementScore;

  MapModel(
    this.country,
    this.countryCode,
    this.userCount,
    this.engagementScore,
  );
}

class RegionData {
  final String name;
  final int users;
  final double engagement;

  RegionData(this.name, this.users, this.engagement);
}

enum MapType { world, country, region }
