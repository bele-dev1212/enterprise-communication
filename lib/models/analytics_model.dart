// Main analytics data model that combines all analytics types
import 'package:flutter/material.dart';

class AnalyticsDashboard {
  final UserGrowthData userGrowth;
  final EngagementMetrics engagement;
  final RetentionData retention;
  final GeographicDistribution geographic;
  final DeviceUsageData deviceUsage;
  final BusinessMetrics business;
  final SystemPerformance performance;
  final LiveActivityData liveData;
  final List<UserAnalytics> userAnalytics;
  final List<TeamAnalytics> teamAnalytics;
  final List<PerformanceMetrics> performanceMetrics;
  final List<ActivityEvent> recentActivities;

  const AnalyticsDashboard({
    required this.userGrowth,
    required this.engagement,
    required this.retention,
    required this.geographic,
    required this.deviceUsage,
    required this.business,
    required this.performance,
    required this.liveData,
    required this.recentActivities,
    this.userAnalytics = const [],
    this.teamAnalytics = const [],
    this.performanceMetrics = const [],
  });

  // Convert to map for storage
  Map<String, dynamic> toMap() {
    return {
      'userGrowth': userGrowth.toMap(),
      'engagement': engagement.toMap(),
      'retention': retention.toMap(),
      'geographic': geographic.toMap(),
      'deviceUsage': deviceUsage.toMap(),
      'business': business.toMap(),
      'performance': performance.toMap(),
      'liveData': liveData.toMap(),
      'userAnalytics': userAnalytics.map((ua) => ua.toMap()).toList(),
      'teamAnalytics': teamAnalytics.map((ta) => ta.toMap()).toList(),
      'performanceMetrics': performanceMetrics.map((pm) => pm.toMap()).toList(),
      'recentActivities': recentActivities.map((ra) => ra.toMap()).toList(),
    };
  }

  // Create from map
  factory AnalyticsDashboard.fromMap(Map<String, dynamic> map) {
    return AnalyticsDashboard(
      userGrowth: UserGrowthData.fromMap(map['userGrowth'] ?? {}),
      engagement: EngagementMetrics.fromMap(map['engagement'] ?? {}),
      retention: RetentionData.fromMap(map['retention'] ?? {}),
      geographic: GeographicDistribution.fromMap(map['geographic'] ?? {}),
      deviceUsage: DeviceUsageData.fromMap(map['deviceUsage'] ?? {}),
      business: BusinessMetrics.fromMap(map['business'] ?? {}),
      performance: SystemPerformance.fromMap(map['performance'] ?? {}),
      liveData: LiveActivityData.fromMap(map['liveData'] ?? {}),
      userAnalytics: List<dynamic>.from(
        map['userAnalytics'] ?? [],
      ).map((ua) => UserAnalytics.fromMap(ua)).toList(),
      teamAnalytics: List<dynamic>.from(
        map['teamAnalytics'] ?? [],
      ).map((ta) => TeamAnalytics.fromMap(ta)).toList(),
      performanceMetrics: List<dynamic>.from(
        map['performanceMetrics'] ?? [],
      ).map((pm) => PerformanceMetrics.fromMap(pm)).toList(),
      recentActivities: List<dynamic>.from(
        map['recentActivities'] ?? [],
      ).map((ra) => ActivityEvent.fromMap(ra)).toList(),
    );
  }
}

// User Growth Data Model
class UserGrowthData {
  final int totalUsers;
  final int activeUsers;
  final int newUsers;
  final double growthRate;
  final List<TimeSeriesPoint> dailyGrowth;
  final List<CohortData> cohortAnalysis;
  final Map<String, int> acquisitionSources;
  final List<UserAnalytics> recentUserActivity;

  const UserGrowthData({
    required this.totalUsers,
    required this.activeUsers,
    required this.newUsers,
    required this.growthRate,
    required this.dailyGrowth,
    required this.cohortAnalysis,
    required this.acquisitionSources,
    this.recentUserActivity = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'newUsers': newUsers,
      'growthRate': growthRate,
      'dailyGrowth': dailyGrowth.map((point) => point.toMap()).toList(),
      'cohortAnalysis': cohortAnalysis.map((cohort) => cohort.toMap()).toList(),
      'acquisitionSources': acquisitionSources,
      'recentUserActivity': recentUserActivity.map((ua) => ua.toMap()).toList(),
    };
  }

  factory UserGrowthData.fromMap(Map<String, dynamic> map) {
    return UserGrowthData(
      totalUsers: map['totalUsers'] ?? 0,
      activeUsers: map['activeUsers'] ?? 0,
      newUsers: map['newUsers'] ?? 0,
      growthRate: (map['growthRate'] ?? 0).toDouble(),
      dailyGrowth: List<dynamic>.from(
        map['dailyGrowth'] ?? [],
      ).map((point) => TimeSeriesPoint.fromMap(point)).toList(),
      cohortAnalysis: List<dynamic>.from(
        map['cohortAnalysis'] ?? [],
      ).map((cohort) => CohortData.fromMap(cohort)).toList(),
      acquisitionSources: Map<String, int>.from(
        map['acquisitionSources'] ?? {},
      ),
      recentUserActivity: List<dynamic>.from(
        map['recentUserActivity'] ?? [],
      ).map((ua) => UserAnalytics.fromMap(ua)).toList(),
    );
  }
}

// Engagement Metrics Model
class EngagementMetrics {
  final double dailyActiveUsers;
  final double weeklyActiveUsers;
  final double monthlyActiveUsers;
  final double messagesPerUser;
  final double sessionDuration;
  final Map<String, double> featureUsage;
  final List<TeamAnalytics> teamEngagement;
  final double overallEngagementRate;

  const EngagementMetrics({
    required this.dailyActiveUsers,
    required this.weeklyActiveUsers,
    required this.monthlyActiveUsers,
    required this.messagesPerUser,
    required this.sessionDuration,
    required this.featureUsage,
    this.teamEngagement = const [],
    this.overallEngagementRate = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'dailyActiveUsers': dailyActiveUsers,
      'weeklyActiveUsers': weeklyActiveUsers,
      'monthlyActiveUsers': monthlyActiveUsers,
      'messagesPerUser': messagesPerUser,
      'sessionDuration': sessionDuration,
      'featureUsage': featureUsage,
      'teamEngagement': teamEngagement.map((te) => te.toMap()).toList(),
      'overallEngagementRate': overallEngagementRate,
    };
  }

  factory EngagementMetrics.fromMap(Map<String, dynamic> map) {
    return EngagementMetrics(
      dailyActiveUsers: (map['dailyActiveUsers'] ?? 0).toDouble(),
      weeklyActiveUsers: (map['weeklyActiveUsers'] ?? 0).toDouble(),
      monthlyActiveUsers: (map['monthlyActiveUsers'] ?? 0).toDouble(),
      messagesPerUser: (map['messagesPerUser'] ?? 0).toDouble(),
      sessionDuration: (map['sessionDuration'] ?? 0).toDouble(),
      featureUsage: Map<String, double>.from(map['featureUsage'] ?? {}),
      teamEngagement: List<dynamic>.from(
        map['teamEngagement'] ?? [],
      ).map((te) => TeamAnalytics.fromMap(te)).toList(),
      overallEngagementRate: (map['overallEngagementRate'] ?? 0).toDouble(),
    );
  }
}

// Retention Data Model
class RetentionData {
  final double d1Retention;
  final double d7Retention;
  final double d30Retention;
  final double d90Retention;
  final int weeklyActiveUsers;
  final int monthlyActiveUsers;
  final double stickiness; // WAU/MAU ratio
  final double churnRate;
  final Map<String, int> dailyActivityUsers;
  final List<RetentionCohort> cohorts;
  final Map<String, double> featureRetentionCorrelation;

  const RetentionData({
    required this.d1Retention,
    required this.d7Retention,
    required this.d30Retention,
    required this.d90Retention,
    required this.weeklyActiveUsers,
    required this.monthlyActiveUsers,
    required this.stickiness,
    required this.churnRate,
    required this.dailyActivityUsers,
    required this.cohorts,
    required this.featureRetentionCorrelation,
  });

  Map<String, dynamic> toMap() {
    return {
      'd1Retention': d1Retention,
      'd7Retention': d7Retention,
      'd30Retention': d30Retention,
      'd90Retention': d90Retention,
      'weeklyActiveUsers': weeklyActiveUsers,
      'monthlyActiveUsers': monthlyActiveUsers,
      'stickiness': stickiness,
      'churnRate': churnRate,
      'dailyActivityUsers': dailyActivityUsers,
      'cohorts': cohorts.map((cohort) => cohort.toMap()).toList(),
      'featureRetentionCorrelation': featureRetentionCorrelation,
    };
  }

  factory RetentionData.fromMap(Map<String, dynamic> map) {
    return RetentionData(
      d1Retention: (map['d1Retention'] ?? 0).toDouble(),
      d7Retention: (map['d7Retention'] ?? 0).toDouble(),
      d30Retention: (map['d30Retention'] ?? 0).toDouble(),
      d90Retention: (map['d90Retention'] ?? 0).toDouble(),
      weeklyActiveUsers: map['weeklyActiveUsers'] ?? 0,
      monthlyActiveUsers: map['monthlyActiveUsers'] ?? 0,
      stickiness: (map['stickiness'] ?? 0).toDouble(),
      churnRate: (map['churnRate'] ?? 0).toDouble(),
      dailyActivityUsers: Map<String, int>.from(
        map['dailyActivityUsers'] ?? {},
      ),
      cohorts: List<dynamic>.from(
        map['cohorts'] ?? [],
      ).map((cohort) => RetentionCohort.fromMap(cohort)).toList(),
      featureRetentionCorrelation: Map<String, double>.from(
        map['featureRetentionCorrelation'] ?? {},
      ),
    );
  }
}

// Geographic Distribution Model
class GeographicDistribution {
  final Map<String, int> usersByCountry;
  final Map<String, int> usersByRegion;
  final Map<String, double> engagementByRegion;
  final Map<String, int> messagesByRegion;
  final Map<String, int> callsByRegion;

  const GeographicDistribution({
    required this.usersByCountry,
    required this.usersByRegion,
    required this.engagementByRegion,
    this.messagesByRegion = const {},
    this.callsByRegion = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'usersByCountry': usersByCountry,
      'usersByRegion': usersByRegion,
      'engagementByRegion': engagementByRegion,
      'messagesByRegion': messagesByRegion,
      'callsByRegion': callsByRegion,
    };
  }

  factory GeographicDistribution.fromMap(Map<String, dynamic> map) {
    return GeographicDistribution(
      usersByCountry: Map<String, int>.from(map['usersByCountry'] ?? {}),
      usersByRegion: Map<String, int>.from(map['usersByRegion'] ?? {}),
      engagementByRegion: Map<String, double>.from(
        map['engagementByRegion'] ?? {},
      ),
      messagesByRegion: Map<String, int>.from(map['messagesByRegion'] ?? {}),
      callsByRegion: Map<String, int>.from(map['callsByRegion'] ?? {}),
    );
  }
}

// Device Usage Data Model
class DeviceUsageData {
  final Map<String, double> platformDistribution;
  final Map<String, Map<String, int>> topDevices;
  final Map<String, double> performanceMetrics;
  final List<PerformanceMetrics> detailedPerformance;
  final Map<String, int> crashReports;

  const DeviceUsageData({
    required this.platformDistribution,
    required this.topDevices,
    required this.performanceMetrics,
    this.detailedPerformance = const [],
    this.crashReports = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'platformDistribution': platformDistribution,
      'topDevices': topDevices,
      'performanceMetrics': performanceMetrics,
      'detailedPerformance': detailedPerformance
          .map((dp) => dp.toMap())
          .toList(),
      'crashReports': crashReports,
    };
  }

  factory DeviceUsageData.fromMap(Map<String, dynamic> map) {
    return DeviceUsageData(
      platformDistribution: Map<String, double>.from(
        map['platformDistribution'] ?? {},
      ),
      topDevices: Map<String, Map<String, int>>.from(map['topDevices'] ?? {}),
      performanceMetrics: Map<String, double>.from(
        map['performanceMetrics'] ?? {},
      ),
      detailedPerformance: List<dynamic>.from(
        map['detailedPerformance'] ?? [],
      ).map((dp) => PerformanceMetrics.fromMap(dp)).toList(),
      crashReports: Map<String, int>.from(map['crashReports'] ?? {}),
    );
  }
}

// Business Metrics Model
class BusinessMetrics {
  final double revenue;
  final double conversionRate;
  final double customerLifetimeValue;
  final double acquisitionCost;
  final Map<String, double> revenueByPlan;
  final int premiumSubscribers;
  final double renewalRate;

  const BusinessMetrics({
    required this.revenue,
    required this.conversionRate,
    required this.customerLifetimeValue,
    required this.acquisitionCost,
    required this.revenueByPlan,
    required this.premiumSubscribers,
    required this.renewalRate,
  });

  Map<String, dynamic> toMap() {
    return {
      'revenue': revenue,
      'conversionRate': conversionRate,
      'customerLifetimeValue': customerLifetimeValue,
      'acquisitionCost': acquisitionCost,
      'revenueByPlan': revenueByPlan,
      'premiumSubscribers': premiumSubscribers,
      'renewalRate': renewalRate,
    };
  }

  factory BusinessMetrics.fromMap(Map<String, dynamic> map) {
    return BusinessMetrics(
      revenue: (map['revenue'] ?? 0).toDouble(),
      conversionRate: (map['conversionRate'] ?? 0).toDouble(),
      customerLifetimeValue: (map['customerLifetimeValue'] ?? 0).toDouble(),
      acquisitionCost: (map['acquisitionCost'] ?? 0).toDouble(),
      revenueByPlan: Map<String, double>.from(map['revenueByPlan'] ?? {}),
      premiumSubscribers: map['premiumSubscribers'] ?? 0,
      renewalRate: (map['renewalRate'] ?? 0).toDouble(),
    );
  }
}

// System Performance Model
class SystemPerformance {
  final double uptime;
  final double responseTime;
  final double errorRate;
  final int activeConnections;
  final double serverLoad;
  final Map<String, double> apiPerformance;
  final List<PerformanceMetrics> userPerformance;

  const SystemPerformance({
    required this.uptime,
    required this.responseTime,
    required this.errorRate,
    required this.activeConnections,
    required this.serverLoad,
    required this.apiPerformance,
    this.userPerformance = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'uptime': uptime,
      'responseTime': responseTime,
      'errorRate': errorRate,
      'activeConnections': activeConnections,
      'serverLoad': serverLoad,
      'apiPerformance': apiPerformance,
      'userPerformance': userPerformance.map((up) => up.toMap()).toList(),
    };
  }

  factory SystemPerformance.fromMap(Map<String, dynamic> map) {
    return SystemPerformance(
      uptime: (map['uptime'] ?? 0).toDouble(),
      responseTime: (map['responseTime'] ?? 0).toDouble(),
      errorRate: (map['errorRate'] ?? 0).toDouble(),
      activeConnections: map['activeConnections'] ?? 0,
      serverLoad: (map['serverLoad'] ?? 0).toDouble(),
      apiPerformance: Map<String, double>.from(map['apiPerformance'] ?? {}),
      userPerformance: List<dynamic>.from(
        map['userPerformance'] ?? [],
      ).map((up) => PerformanceMetrics.fromMap(up)).toList(),
    );
  }
}

// Live Activity Data Model
class LiveActivityData {
  final int usersOnline;
  final int activeConversations;
  final int ongoingCalls;
  final int messagesPerMinute;
  final int filesUploaded;
  final int announcementsPublished;
  final int pollsCreated;
  final List<ActivityEvent> recentActivities;
  final int currentUsers;
  final int activeCalls;
  final int activeSessions;
  final double engagementRate;

  const LiveActivityData({
    required this.usersOnline,
    required this.activeConversations,
    required this.ongoingCalls,
    required this.messagesPerMinute,
    required this.currentUsers,
    required this.activeCalls,
    required this.activeSessions,
    required this.engagementRate,
    this.filesUploaded = 0,
    this.announcementsPublished = 0,
    this.pollsCreated = 0,
    this.recentActivities = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'usersOnline': usersOnline,
      'activeConversations': activeConversations,
      'ongoingCalls': ongoingCalls,
      'messagesPerMinute': messagesPerMinute,
      'filesUploaded': filesUploaded,
      'announcementsPublished': announcementsPublished,
      'pollsCreated': pollsCreated,
      'recentActivities': recentActivities.map((ra) => ra.toMap()).toList(),
      'currentUsers': currentUsers,
      'activeCalls': activeCalls,
      'activeSessions': activeSessions,
      'engagementRate': engagementRate,
    };
  }

  factory LiveActivityData.fromMap(Map<String, dynamic> map) {
    return LiveActivityData(
      usersOnline: map['usersOnline'] ?? 0,
      activeConversations: map['activeConversations'] ?? 0,
      ongoingCalls: map['ongoingCalls'] ?? 0,
      messagesPerMinute: map['messagesPerMinute'] ?? 0,
      filesUploaded: map['filesUploaded'] ?? 0,
      announcementsPublished: map['announcementsPublished'] ?? 0,
      pollsCreated: map['pollsCreated'] ?? 0,
      recentActivities: List<dynamic>.from(
        map['recentActivities'] ?? [],
      ).map((ra) => ActivityEvent.fromMap(ra)).toList(),
      currentUsers:
          (map['currentUsers'] as int?) ?? (map['activeUsers'] as int?) ?? 2345,
      activeCalls:
          (map['activeCalls'] as int?) ?? (map['ongoingCalls'] as int?) ?? 67,
      activeSessions:
          (map['activeSessions'] as int?) ??
          (map['currentSessions'] as int?) ??
          1890,
      engagementRate:
          (map['engagementRate'] as double?) ??
          (map['retentionRate'] as double?) ??
          4.2,
    );
  }
}

// Heatmap Data Model
class HeatmapData {
  final Map<String, Map<String, int>> weeklyActivity;
  final Map<String, double> peakHours;
  final Map<String, String> busiestDayTime;
  final List<ActivityPattern> patterns;
  final Map<String, Map<String, int>> featureUsageByHour;

  const HeatmapData({
    required this.weeklyActivity,
    required this.peakHours,
    required this.busiestDayTime,
    required this.patterns,
    required this.featureUsageByHour,
  });

  Map<String, dynamic> toMap() {
    return {
      'weeklyActivity': weeklyActivity,
      'peakHours': peakHours,
      'busiestDayTime': busiestDayTime,
      'patterns': patterns.map((pattern) => pattern.toMap()).toList(),
      'featureUsageByHour': featureUsageByHour,
    };
  }

  factory HeatmapData.fromMap(Map<String, dynamic> map) {
    return HeatmapData(
      weeklyActivity: Map<String, Map<String, int>>.from(
        map['weeklyActivity'] ?? {},
      ),
      peakHours: Map<String, double>.from(map['peakHours'] ?? {}),
      busiestDayTime: Map<String, String>.from(map['busiestDayTime'] ?? {}),
      patterns: List<dynamic>.from(
        map['patterns'] ?? [],
      ).map((pattern) => ActivityPattern.fromMap(pattern)).toList(),
      featureUsageByHour: Map<String, Map<String, int>>.from(
        map['featureUsageByHour'] ?? {},
      ),
    );
  }
}

// Helper data classes
class TimeSeriesPoint {
  final DateTime date;
  final int value;
  final double percentageChange;

  const TimeSeriesPoint({
    required this.date,
    required this.value,
    required this.percentageChange,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date.millisecondsSinceEpoch,
      'value': value,
      'percentageChange': percentageChange,
    };
  }

  factory TimeSeriesPoint.fromMap(Map<String, dynamic> map) {
    return TimeSeriesPoint(
      date: DateTime.fromMillisecondsSinceEpoch(map['date']),
      value: map['value'] ?? 0,
      percentageChange: (map['percentageChange'] ?? 0).toDouble(),
    );
  }
}

class CohortData {
  final String cohortId;
  final DateTime signupDate;
  final Map<String, double> retentionRates; // day1, day7, day30
  final double totalUsers;
  final double lifetimeValue;

  const CohortData({
    required this.cohortId,
    required this.signupDate,
    required this.retentionRates,
    required this.totalUsers,
    this.lifetimeValue = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'cohortId': cohortId,
      'signupDate': signupDate.millisecondsSinceEpoch,
      'retentionRates': retentionRates,
      'totalUsers': totalUsers,
      'lifetimeValue': lifetimeValue,
    };
  }

  factory CohortData.fromMap(Map<String, dynamic> map) {
    return CohortData(
      cohortId: map['cohortId'],
      signupDate: DateTime.fromMillisecondsSinceEpoch(map['signupDate']),
      retentionRates: Map<String, double>.from(map['retentionRates'] ?? {}),
      totalUsers: (map['totalUsers'] ?? 0).toDouble(),
      lifetimeValue: (map['lifetimeValue'] ?? 0).toDouble(),
    );
  }
}

class RetentionCohort {
  final String period;
  final int signups;
  final Map<int, double> retentionByDay; // day: percentage
  final double lifetimeValue;
  final String id;
  final String cohortId;
  final int totalUsers;
  const RetentionCohort({
    required this.period,
    required this.id,
    required this.totalUsers,
    required this.signups,
    required this.retentionByDay,
    this.lifetimeValue = 0.0,
    required this.cohortId,
  });

  Map<String, dynamic> toMap() {
    return {
      'period': period,
      'signups': signups,
      'retentionByDay': retentionByDay,
      'lifetimeValue': lifetimeValue,
    };
  }

  factory RetentionCohort.fromMap(Map<String, dynamic> map) {
    return RetentionCohort(
      period: map['period'],
      signups: map['signups'] ?? 0,
      retentionByDay: Map<int, double>.from(map['retentionByDay'] ?? {}),
      lifetimeValue: (map['lifetimeValue'] ?? 0).toDouble(),
      id: map['id'] ?? map['_id'] ?? '',
      cohortId:
          map['cohortId'] ??
          map['cohort_id'] ??
          'Cohort_${map['period'] ?? ''}',
      totalUsers: map['totalUsers'] ?? map['signups'] ?? 0,
    );
  }
}

class ActivityPattern {
  final String patternType; // "morning_peak", "evening_surge", etc.
  final String description;
  final double intensity;
  final List<String> recommendedActions;

  const ActivityPattern({
    required this.patternType,
    required this.description,
    required this.intensity,
    required this.recommendedActions,
  });

  Map<String, dynamic> toMap() {
    return {
      'patternType': patternType,
      'description': description,
      'intensity': intensity,
      'recommendedActions': recommendedActions,
    };
  }

  factory ActivityPattern.fromMap(Map<String, dynamic> map) {
    return ActivityPattern(
      patternType: map['patternType'],
      description: map['description'],
      intensity: (map['intensity'] ?? 0).toDouble(),
      recommendedActions: List<String>.from(map['recommendedActions'] ?? []),
    );
  }
}

// Activity Event Model (from your live_activity_stream.dart)
class ActivityEvent {
  final String id;
  final ActivityType type;
  final String userId;
  final String userName;
  final String description;
  final DateTime timestamp;
  final ActivityPriority priority;
  final String? additionalInfo;
  final Map<String, dynamic>? metadata;

  const ActivityEvent({
    required this.id,
    required this.type,
    required this.userId,
    required this.userName,
    required this.description,
    required this.timestamp,
    this.priority = ActivityPriority.normal,
    this.additionalInfo,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'userId': userId,
      'userName': userName,
      'description': description,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'priority': priority.index,
      'additionalInfo': additionalInfo,
      'metadata': metadata,
    };
  }

  factory ActivityEvent.fromMap(Map<String, dynamic> map) {
    return ActivityEvent(
      id: map['id'],
      type: ActivityType.values[map['type'] ?? 0],
      userId: map['userId'],
      userName: map['userName'],
      description: map['description'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      priority: ActivityPriority.values[map['priority'] ?? 1],
      additionalInfo: map['additionalInfo'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }
}

enum ActivityType {
  userJoined,
  userLeft,
  messageSent,
  videoCallStarted,
  videoCallEnded,
  fileUploaded,
  systemAlert,
  userMentioned,
  reactionAdded,
  announcementPublished,
  pollCreated,
  pollVoted,
}

enum ActivityPriority { low, normal, high, critical }

// Your existing models (included for completeness)
class UserAnalytics {
  final String userId;
  final DateTime date;
  final int messagesSent;
  final int messagesReceived;
  final int callsMade;
  final int callsReceived;
  final int filesShared;
  final int announcementsRead;
  final int pollsParticipated;
  final Duration timeInApp;
  final Map<String, int> featureUsage;
  final List<UserSession> sessions;
  final List<int> monthlyActivity;
  UserAnalytics({
    required this.userId,
    required this.date,
    this.monthlyActivity = const [],
    this.messagesSent = 0,
    this.messagesReceived = 0,
    this.callsMade = 0,
    this.callsReceived = 0,
    this.filesShared = 0,
    this.announcementsRead = 0,
    this.pollsParticipated = 0,
    this.timeInApp = Duration.zero,
    this.featureUsage = const {},
    this.sessions = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'monthlyActivity': monthlyActivity,
      'date': date.millisecondsSinceEpoch,
      'messagesSent': messagesSent,
      'messagesReceived': messagesReceived,
      'callsMade': callsMade,
      'callsReceived': callsReceived,
      'filesShared': filesShared,
      'announcementsRead': announcementsRead,
      'pollsParticipated': pollsParticipated,
      'timeInApp': timeInApp.inMinutes,
      'featureUsage': featureUsage,
      'sessions': sessions.map((s) => s.toMap()).toList(),
    };
  }

  UserAnalytics copyWith({
    String? userId,
    DateTime? date,
    int? messagesSent,
    int? messagesReceived,
    List<int>? monthlyActivity,
    int? callsMade,
    int? callsReceived,
    int? filesShared,
    int? announcementsRead,
    int? pollsParticipated,
    Duration? timeInApp,
    Map<String, int>? featureUsage,
    List<UserSession>? sessions,
  }) {
    return UserAnalytics(
      monthlyActivity: monthlyActivity ?? this.monthlyActivity,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      messagesSent: messagesSent ?? this.messagesSent,
      messagesReceived: messagesReceived ?? this.messagesReceived,
      callsMade: callsMade ?? this.callsMade,
      callsReceived: callsReceived ?? this.callsReceived,
      filesShared: filesShared ?? this.filesShared,
      announcementsRead: announcementsRead ?? this.announcementsRead,
      pollsParticipated: pollsParticipated ?? this.pollsParticipated,
      timeInApp: timeInApp ?? this.timeInApp,
      featureUsage: featureUsage ?? this.featureUsage,
      sessions: sessions ?? this.sessions,
    );
  }

  factory UserAnalytics.fromMap(Map<String, dynamic> map) {
    return UserAnalytics(
      userId: map['userId'],
      date: DateTime.fromMillisecondsSinceEpoch(map['date']),
      messagesSent: map['messagesSent'] ?? 0,
      messagesReceived: map['messagesReceived'] ?? 0,
      monthlyActivity: List<int>.from(map['monthlyActivity'] ?? []),
      callsMade: map['callsMade'] ?? 0,
      callsReceived: map['callsReceived'] ?? 0,
      filesShared: map['filesShared'] ?? 0,
      announcementsRead: map['announcementsRead'] ?? 0,
      pollsParticipated: map['pollsParticipated'] ?? 0,
      timeInApp: Duration(minutes: map['timeInApp'] ?? 0),
      featureUsage: Map<String, int>.from(map['featureUsage'] ?? {}),
      sessions: List<dynamic>.from(
        map['sessions'] ?? [],
      ).map((s) => UserSession.fromMap(s)).toList(),
    );
  }
}

class UserSession {
  final DateTime startTime;
  final DateTime endTime;
  final String platform;
  final String appVersion;
  final Map<String, dynamic> events;

  UserSession({
    required this.startTime,
    required this.endTime,
    required this.platform,
    required this.appVersion,
    this.events = const {},
  });

  Duration get duration => endTime.difference(startTime);

  Map<String, dynamic> toMap() {
    return {
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime.millisecondsSinceEpoch,
      'platform': platform,
      'appVersion': appVersion,
      'events': events,
    };
  }

  factory UserSession.fromMap(Map<String, dynamic> map) {
    return UserSession(
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime']),
      endTime: DateTime.fromMillisecondsSinceEpoch(map['endTime']),
      platform: map['platform'],
      appVersion: map['appVersion'],
      events: Map<String, dynamic>.from(map['events'] ?? {}),
    );
  }
}

class TeamAnalytics {
  final String teamId;
  final DateTime date;
  final int totalMessages;
  final int totalCalls;
  final int totalFiles;
  final int activeUsers;
  final double engagementRate;
  final Map<String, int> departmentUsage;
  final List<PopularFeature> popularFeatures;

  TeamAnalytics({
    required this.teamId,
    required this.date,
    this.totalMessages = 0,
    this.totalCalls = 0,
    this.totalFiles = 0,
    this.activeUsers = 0,
    this.engagementRate = 0.0,
    this.departmentUsage = const {},
    this.popularFeatures = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'teamId': teamId,
      'date': date.millisecondsSinceEpoch,
      'totalMessages': totalMessages,
      'totalCalls': totalCalls,
      'totalFiles': totalFiles,
      'activeUsers': activeUsers,
      'engagementRate': engagementRate,
      'departmentUsage': departmentUsage,
      'popularFeatures': popularFeatures.map((f) => f.toMap()).toList(),
    };
  }

  factory TeamAnalytics.fromMap(Map<String, dynamic> map) {
    return TeamAnalytics(
      teamId: map['teamId'],
      date: DateTime.fromMillisecondsSinceEpoch(map['date']),
      totalMessages: map['totalMessages'] ?? 0,
      totalCalls: map['totalCalls'] ?? 0,
      totalFiles: map['totalFiles'] ?? 0,
      activeUsers: map['activeUsers'] ?? 0,
      engagementRate: (map['engagementRate'] ?? 0).toDouble(),
      departmentUsage: Map<String, int>.from(map['departmentUsage'] ?? {}),
      popularFeatures: List<dynamic>.from(
        map['popularFeatures'] ?? [],
      ).map((f) => PopularFeature.fromMap(f)).toList(),
    );
  }
}

class PopularFeature {
  final String featureName;
  final int usageCount;
  final double satisfactionScore;

  PopularFeature({
    required this.featureName,
    required this.usageCount,
    this.satisfactionScore = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'featureName': featureName,
      'usageCount': usageCount,
      'satisfactionScore': satisfactionScore,
    };
  }

  factory PopularFeature.fromMap(Map<String, dynamic> map) {
    return PopularFeature(
      featureName: map['featureName'],
      usageCount: map['usageCount'],
      satisfactionScore: (map['satisfactionScore'] ?? 0).toDouble(),
    );
  }
}

class PerformanceMetrics {
  final String userId;
  final DateTime timestamp;
  final double appStartTime;
  final double messageSendTime;
  final double fileUploadTime;
  final double callConnectionTime;
  final int memoryUsage;
  final double cpuUsage;
  final String networkType;
  final double batteryLevel;

  PerformanceMetrics({
    required this.userId,
    required this.timestamp,
    this.appStartTime = 0.0,
    this.messageSendTime = 0.0,
    this.fileUploadTime = 0.0,
    this.callConnectionTime = 0.0,
    this.memoryUsage = 0,
    this.cpuUsage = 0.0,
    this.networkType = 'unknown',
    this.batteryLevel = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'appStartTime': appStartTime,
      'messageSendTime': messageSendTime,
      'fileUploadTime': fileUploadTime,
      'callConnectionTime': callConnectionTime,
      'memoryUsage': memoryUsage,
      'cpuUsage': cpuUsage,
      'networkType': networkType,
      'batteryLevel': batteryLevel,
    };
  }

  factory PerformanceMetrics.fromMap(Map<String, dynamic> map) {
    return PerformanceMetrics(
      userId: map['userId'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      appStartTime: (map['appStartTime'] ?? 0).toDouble(),
      messageSendTime: (map['messageSendTime'] ?? 0).toDouble(),
      fileUploadTime: (map['fileUploadTime'] ?? 0).toDouble(),
      callConnectionTime: (map['callConnectionTime'] ?? 0).toDouble(),
      memoryUsage: map['memoryUsage'] ?? 0,
      cpuUsage: (map['cpuUsage'] ?? 0).toDouble(),
      networkType: map['networkType'] ?? 'unknown',
      batteryLevel: (map['batteryLevel'] ?? 0).toDouble(),
    );
  }
}
