class GeographicData {
  final String country;
  final String region;
  final int userCount;
  final int sessions;
  final int crashes;
  final double engagementScore;
  final double latitude;
  final double longitude;
  final Map<String, int> usersByRegion;
  final Map<String, int> usersByCountry;
  final Map<String, double> engagementByRegion;

  GeographicData({
    required this.country,
    required this.region,
    required this.userCount,
    required this.sessions,
    required this.crashes,
    required this.engagementScore,
    required this.latitude,
    required this.longitude,
    Map<String, int>? usersByRegion,
    Map<String, int>? usersByCountry,
    Map<String, double>? engagementByRegion,
  }) : usersByRegion = usersByRegion ?? {},
       usersByCountry = usersByCountry ?? {},
       engagementByRegion = engagementByRegion ?? {};

  // FIXED: Corrected factory method with proper type safety and validation
  factory GeographicData.fromJson(Map<String, dynamic> json) {
    try {
      // Validate required fields
      if (json['country'] == null) {
        throw FormatException('GeographicData requires country field');
      }

      // FIXED: Properly handle usersByCountry - it should be a Map, not an int
      final usersByCountry = _parseUsersByCountry(json['usersByCountry']);

      // FIXED: Properly handle usersByRegion with type safety
      final usersByRegion = _parseStringIntMap(json['usersByRegion']);

      // FIXED: Properly handle engagementByRegion with type safety
      final engagementByRegion = _parseStringDoubleMap(
        json['engagementByRegion'],
      );

      return GeographicData(
        country: json['country'] as String,
        region: json['region'] as String? ?? '',
        userCount: _safeIntParse(json['userCount']),
        sessions: _safeIntParse(json['sessions']),
        crashes: _safeIntParse(json['crashes']),
        engagementScore: _safeDoubleParse(json['engagementScore']),
        latitude: _safeDoubleParse(json['latitude']),
        longitude: _safeDoubleParse(json['longitude']),
        usersByRegion: usersByRegion,
        usersByCountry: usersByCountry,
        engagementByRegion: engagementByRegion,
      );
    } catch (e) {
      throw FormatException('Failed to parse GeographicData: $e');
    }
  }

  // FIXED: Helper method to safely parse usersByCountry
  static Map<String, int> _parseUsersByCountry(dynamic data) {
    if (data == null) return {};

    if (data is Map<String, dynamic>) {
      return data.map(
        (key, value) => MapEntry(key.toString(), _safeIntParse(value)),
      );
    }

    // If it's a single int, create a default map with the country
    if (data is int) {
      return {'default': data};
    }

    return {};
  }

  // FIXED: Helper method to safely parse string to int map
  static Map<String, int> _parseStringIntMap(dynamic data) {
    if (data == null) return {};

    if (data is Map<String, dynamic>) {
      return data.map(
        (key, value) => MapEntry(key.toString(), _safeIntParse(value)),
      );
    }

    return {};
  }

  // FIXED: Helper method to safely parse string to double map
  static Map<String, double> _parseStringDoubleMap(dynamic data) {
    if (data == null) return {};

    if (data is Map<String, dynamic>) {
      return data.map(
        (key, value) => MapEntry(key.toString(), _safeDoubleParse(value)),
      );
    }

    return {};
  }

  // FIXED: Safe integer parsing with fallback
  static int _safeIntParse(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  // FIXED: Safe double parsing with fallback
  static double _safeDoubleParse(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  // FIXED: Improved toJson method that includes all fields
  Map<String, dynamic> toJson() {
    return {
      'country': country,
      'region': region,
      'userCount': userCount,
      'sessions': sessions,
      'crashes': crashes,
      'engagementScore': engagementScore,
      'latitude': latitude,
      'longitude': longitude,
      'usersByRegion': usersByRegion,
      'usersByCountry': usersByCountry,
      'engagementByRegion': engagementByRegion,
    };
  }

  // FIXED: Create a copyWith method for immutability
  GeographicData copyWith({
    String? country,
    String? region,
    int? userCount,
    int? sessions,
    int? crashes,
    double? engagementScore,
    double? latitude,
    double? longitude,
    Map<String, int>? usersByRegion,
    Map<String, int>? usersByCountry,
    Map<String, double>? engagementByRegion,
  }) {
    return GeographicData(
      country: country ?? this.country,
      region: region ?? this.region,
      userCount: userCount ?? this.userCount,
      sessions: sessions ?? this.sessions,
      crashes: crashes ?? this.crashes,
      engagementScore: engagementScore ?? this.engagementScore,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      usersByRegion: usersByRegion ?? this.usersByRegion,
      usersByCountry: usersByCountry ?? this.usersByCountry,
      engagementByRegion: engagementByRegion ?? this.engagementByRegion,
    );
  }

  // FIXED: Add equality and hashcode for proper value comparison
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is GeographicData &&
        other.country == country &&
        other.region == region &&
        other.userCount == userCount &&
        other.sessions == sessions &&
        other.crashes == crashes &&
        other.engagementScore == engagementScore &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        _mapEquals(other.usersByRegion, usersByRegion) &&
        _mapEquals(other.usersByCountry, usersByCountry) &&
        _mapEqualsDouble(other.engagementByRegion, engagementByRegion);
  }

  @override
  int get hashCode {
    return Object.hash(
      country,
      region,
      userCount,
      sessions,
      crashes,
      engagementScore,
      latitude,
      longitude,
      Object.hashAll(usersByRegion.entries),
      Object.hashAll(usersByCountry.entries),
      Object.hashAll(engagementByRegion.entries),
    );
  }

  // Helper method for map equality
  bool _mapEquals<T>(Map<String, T> map1, Map<String, T> map2) {
    if (map1.length != map2.length) return false;
    for (final key in map1.keys) {
      if (!map2.containsKey(key) || map1[key] != map2[key]) {
        return false;
      }
    }
    return true;
  }

  // Helper method for double map equality with precision
  bool _mapEqualsDouble(Map<String, double> map1, Map<String, double> map2) {
    if (map1.length != map2.length) return false;
    for (final key in map1.keys) {
      if (!map2.containsKey(key)) return false;
      // Compare doubles with precision
      if ((map1[key]! - map2[key]!).abs() > 0.0001) {
        return false;
      }
    }
    return true;
  }

  // FIXED: Improved toString method with more details
  @override
  String toString() {
    return 'GeographicData('
        'country: $country, '
        'region: $region, '
        'userCount: $userCount, '
        'sessions: $sessions, '
        'crashes: $crashes, '
        'engagementScore: $engagementScore, '
        'coordinates: ($latitude, $longitude), '
        'regions: ${usersByRegion.length}, '
        'countries: ${usersByCountry.length}'
        ')';
  }

  // FIXED: Add utility methods for common operations
  int get totalUsersAcrossRegions {
    return usersByRegion.values.fold(0, (sum, count) => sum + count);
  }

  int get totalUsersAcrossCountries {
    return usersByCountry.values.fold(0, (sum, count) => sum + count);
  }

  double get averageEngagementScore {
    if (engagementByRegion.isEmpty) return engagementScore;
    final scores = engagementByRegion.values;
    return scores.reduce((a, b) => a + b) / scores.length;
  }

  List<String> get topRegionsByUsers {
    final entries = usersByRegion.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.map((entry) => entry.key).toList();
  }

  List<String> get topCountriesByUsers {
    final entries = usersByCountry.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.map((entry) => entry.key).toList();
  }

  // FIXED: Method to validate data consistency
  bool get isValid {
    return country.isNotEmpty &&
        userCount >= 0 &&
        sessions >= 0 &&
        crashes >= 0 &&
        engagementScore >= 0 &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  // FIXED: Method to get summary statistics
  Map<String, dynamic> get summary {
    return {
      'totalRegions': usersByRegion.length,
      'totalCountries': usersByCountry.length,
      'totalUsers': userCount,
      'totalSessions': sessions,
      'totalCrashes': crashes,
      'averageEngagement': averageEngagementScore,
      'topRegion': topRegionsByUsers.isNotEmpty
          ? topRegionsByUsers.first
          : 'N/A',
      'topCountry': topCountriesByUsers.isNotEmpty
          ? topCountriesByUsers.first
          : 'N/A',
    };
  }
}
