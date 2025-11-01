import 'package:enterprise_communication_pro/models/analytics_model.dart';
import 'package:enterprise_communication_pro/widgets/models/geographic_model.dart';

class AnalyticsDashboardData {
  final UserGrowthData userGrowth;
  final RetentionData retentionData;
  final DeviceUsageData deviceData;
  final GeographicData geographicData;
  final UserAnalytics userAnalytics;
  final TeamAnalytics teamAnalytics;
  final List<PerformanceMetrics> performanceMetrics;
  final List<ActivityEvent> recentActivities;
  final Map<String, List<int>> heatMapData;
  final LiveActivityData? liveData; // Make this optional from API

  AnalyticsDashboardData({
    required this.userGrowth,
    required this.retentionData,
    required this.deviceData,
    required this.geographicData,
    required this.userAnalytics,
    required this.teamAnalytics,
    required this.performanceMetrics,
    required this.recentActivities,
    required this.heatMapData,
    this.liveData, // Optional
  });

  factory AnalyticsDashboardData.fromMap(Map<String, dynamic> map) {
    return AnalyticsDashboardData(
      userGrowth: UserGrowthData.fromMap(map['userGrowth'] ?? {}),
      retentionData: RetentionData.fromMap(map['retentionData'] ?? {}),
      deviceData: DeviceUsageData.fromMap(map['deviceData'] ?? {}),
      geographicData: GeographicData.fromJson(
        map['geographicData'] ?? {},
      ), // FIXED: .fromMap
      userAnalytics: UserAnalytics.fromMap(map['userAnalytics'] ?? {}),
      teamAnalytics: TeamAnalytics.fromMap(map['teamAnalytics'] ?? {}),
      performanceMetrics: (map['performanceMetrics'] as List<dynamic>? ?? [])
          .map<PerformanceMetrics>((pm) => PerformanceMetrics.fromMap(pm))
          .toList(),
      recentActivities: (map['recentActivities'] as List<dynamic>? ?? [])
          .map<ActivityEvent>((ra) => ActivityEvent.fromMap(ra))
          .toList(),
      heatMapData: Map<String, List<int>>.from(map['heatMapData'] ?? {}),
      liveData: map['liveData'] != null
          ? LiveActivityData.fromMap(map['liveData'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userGrowth': userGrowth.toMap(),
      'retentionData': retentionData.toMap(),
      'deviceData': deviceData.toMap(),
      'geographicData': geographicData.toJson(), // FIXED: consistency
      'userAnalytics': userAnalytics.toMap(),
      'teamAnalytics': teamAnalytics.toMap(),
      'performanceMetrics': performanceMetrics.map((pm) => pm.toMap()).toList(),
      'recentActivities': recentActivities.map((ra) => ra.toMap()).toList(),
      'heatMapData': heatMapData, // ADDED: missing field
      'liveData': liveData?.toMap(), // ADDED: if exists
    };
  }
}
