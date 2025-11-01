import 'package:enterprise_communication_pro/widgets/models/geographic_model.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/analytics_model.dart';
import '../models/analytics_dashboard_model.dart';
import '../models/user_model.dart';
import '../models/video_call_model.dart';

class AnalyticsService {
  final FirebaseAnalytics _firebaseAnalytics = FirebaseAnalytics.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Firebase is automatically initialized, no need for manual init
      _isInitialized = true;
      print('Analytics service initialized successfully');
    } catch (e) {
      print('Failed to initialize analytics: $e');
      throw Exception('Failed to initialize analytics service: $e');
    }
  }

  // Main method to get comprehensive dashboard data
  Future<dynamic> getDashboardData(DateTimeRange dateRange) async {
    try {
      final userGrowth = await _getUserGrowthData(dateRange);
      final engagement = await _getEngagementMetrics(dateRange);
      final retention = await _getRetentionData(dateRange);
      final geographic = await _getGeographicDistribution(dateRange);
      final deviceUsage = await _getDeviceUsageData(dateRange);
      final business = await _getBusinessMetrics(dateRange);
      final performance = await _getSystemPerformance(dateRange);
      final liveData = await _getLiveActivityData();
      final recentActivities = await _getRecentActivities(50);
      final userAnalytics = await _getUserAnalyticsForPeriod(dateRange);
      final teamAnalytics = await _getTeamAnalyticsForPeriod(dateRange);
      final performanceMetrics = await _getPerformanceMetricsForPeriod(
        dateRange,
      );

      // Return AnalyticsDashboardData (the one used in your screens)
      return AnalyticsDashboardData(
        userGrowth: userGrowth,
        retentionData: retention,
        deviceData: deviceUsage,
        geographicData: geographic,
        userAnalytics: UserAnalytics(
          userId: 'system',
          date: DateTime.now(),
        ), // Default user analytics
        teamAnalytics: TeamAnalytics(
          teamId: 'system',
          date: DateTime.now(),
        ), // Default team analytics
        performanceMetrics: performanceMetrics,
        recentActivities: recentActivities,
        heatMapData: await _getHeatMapData(),
      );
    } catch (e) {
      print('Error getting dashboard data: $e');
      throw Exception('Failed to load analytics dashboard: $e');
    }
  }

  // User Growth Data
  Future<UserGrowthData> _getUserGrowthData(DateTimeRange dateRange) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('user_growth')
        .get();

    if (snapshot.exists) {
      return UserGrowthData.fromMap(snapshot.data()!);
    }

    // Return mock data if no data exists
    return UserGrowthData(
      totalUsers: 12547,
      activeUsers: 8456,
      newUsers: 234,
      growthRate: 15.3,
      dailyGrowth: _generateMockDailyGrowth(dateRange),
      cohortAnalysis: _generateMockCohortAnalysis(),
      acquisitionSources: {
        'Organic': 6542,
        'Referral': 2341,
        'Paid Ads': 1564,
        'Social Media': 2100,
      },
      recentUserActivity: [],
    );
  }

  // Engagement Metrics
  Future<EngagementMetrics> _getEngagementMetrics(
    DateTimeRange dateRange,
  ) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('engagement_metrics')
        .get();

    if (snapshot.exists) {
      return EngagementMetrics.fromMap(snapshot.data()!);
    }

    return EngagementMetrics(
      dailyActiveUsers: 8456,
      weeklyActiveUsers: 11234,
      monthlyActiveUsers: 12547,
      messagesPerUser: 24.7,
      sessionDuration: 12.5,
      featureUsage: {
        'messaging': 95.6,
        'video_calls': 78.3,
        'file_sharing': 65.2,
        'announcements': 45.1,
        'polls': 32.8,
      },
      teamEngagement: [],
      overallEngagementRate: 68.4,
    );
  }

  // Retention Data
  Future<RetentionData> _getRetentionData(DateTimeRange dateRange) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('retention_data')
        .get();

    if (snapshot.exists) {
      return RetentionData.fromMap(snapshot.data()!);
    }

    return RetentionData(
      d1Retention: 65.3,
      d7Retention: 42.1,
      d30Retention: 28.7,
      d90Retention: 18.9,
      weeklyActiveUsers: 11234,
      monthlyActiveUsers: 12547,
      stickiness: 35.6,
      churnRate: 4.2,
      cohorts: _generateMockRetentionCohorts(),
      featureRetentionCorrelation: {
        'messaging': 0.85,
        'video_calls': 0.72,
        'file_sharing': 0.68,
        'announcements': 0.45,
      },
      dailyActivityUsers: {},
    );
  }

  // Geographic Distribution
  Future<GeographicData> _getGeographicDistribution(
    DateTimeRange dateRange,
  ) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('geographic_distribution')
        .get();

    if (snapshot.exists) {
      // Convert GeographicDistribution to GeographicData
      final data = snapshot.data()!;
      return GeographicData(
        country:
            data['country'] as String? ?? 'Unknown', // Provide default country
        region:
            data['region'] as String? ?? 'Unknown', // Provide default region
        userCount:
            data['userCount'] as int? ?? 0, // Default to 0 instead of null
        sessions: data['sessions'] as int? ?? 0,
        crashes: data['crashes'] as int? ?? 0,
        engagementScore: (data['engagementScore'] as double?) ?? 0.0,
        latitude: (data['latitude'] as double?) ?? 0.0,
        longitude: (data['longitude'] as double?) ?? 0.0,
        usersByRegion: Map<String, int>.from(data['usersByRegion'] ?? {}),
        usersByCountry: Map<String, int>.from(data['usersByCountry'] ?? {}),
        engagementByRegion: Map<String, double>.from(
          data['engagementByRegion'] ?? {},
        ),
      );
    }

    // Return mock data as GeographicData
    return GeographicData(
      country: 'Multiple', // Since you have multiple countries
      region: 'Global', // Since you have multiple regions
      userCount:
          4560 + 2341 + 1567 + 1234 + 987 + 876 + 765 + 654, // Sum of all users
      sessions: 0, // You didn't provide this
      crashes: 0, // You didn't provide this
      engagementScore: 4.14, // Average of engagement scores
      latitude: 0.0,
      longitude: 0.0,
      usersByRegion: {
        'North America': 6127,
        'Europe': 4204,
        'Asia Pacific': 2216,
      },
      usersByCountry: {
        'United States': 4560,
        'United Kingdom': 2341,
        'Canada': 1567,
        'Australia': 1234,
        'Germany': 987,
        'France': 876,
        'Japan': 765,
        'India': 654,
      },
      engagementByRegion: {
        'North America': 4.15, // Average of US, Canada engagement
        'Europe': 3.8, // Average of UK, Germany, France engagement
        'Asia Pacific': 4.47, // Average of Australia, Japan, India engagement
      },
    );
  }

  // Device Usage Data
  Future<DeviceUsageData> _getDeviceUsageData(DateTimeRange dateRange) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('device_usage')
        .get();

    if (snapshot.exists) {
      return DeviceUsageData.fromMap(snapshot.data()!);
    }

    return DeviceUsageData(
      platformDistribution: {
        'iOS': 38.2,
        'Android': 32.1,
        'Web': 18.7,
        'Desktop': 11.0,
      },
      topDevices: {
        'iPhone 14': {'users': 845, 'crashes': 12},
        'Samsung Galaxy S23': {'users': 723, 'crashes': 8},
        'iPad Pro': {'users': 456, 'crashes': 15},
        'Google Pixel 7': {'users': 389, 'crashes': 6},
        'iPhone 13': {'users': 345, 'crashes': 9},
      },
      performanceMetrics: {
        'avgAppLaunchTime': 2.3,
        'messageSendSuccessRate': 99.8,
        'videoCallConnectTime': 4.1,
        'fileUploadSuccessRate': 98.5,
      },
      detailedPerformance: [],
      crashReports: {'iOS': 45, 'Android': 67, 'Web': 12, 'Desktop': 8},
    );
  }

  // Business Metrics
  Future<BusinessMetrics> _getBusinessMetrics(DateTimeRange dateRange) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('business_metrics')
        .get();

    if (snapshot.exists) {
      return BusinessMetrics.fromMap(snapshot.data()!);
    }

    return BusinessMetrics(
      revenue: 125000.0,
      conversionRate: 12.5,
      customerLifetimeValue: 156.78,
      acquisitionCost: 45.30,
      revenueByPlan: {'Basic': 25000.0, 'Pro': 75000.0, 'Enterprise': 25000.0},
      premiumSubscribers: 1250,
      renewalRate: 92.3,
    );
  }

  // System Performance
  Future<SystemPerformance> _getSystemPerformance(
    DateTimeRange dateRange,
  ) async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('system_performance')
        .get();

    if (snapshot.exists) {
      return SystemPerformance.fromMap(snapshot.data()!);
    }

    return SystemPerformance(
      uptime: 99.8,
      responseTime: 120.5,
      errorRate: 0.2,
      activeConnections: 2345,
      serverLoad: 65.3,
      apiPerformance: {
        'messaging': 85.2,
        'calls': 92.1,
        'files': 78.6,
        'authentication': 98.7,
        'average': 88.7,
      },
      userPerformance: [],
    );
  }

  // Live Activity Data
  Future<LiveActivityData> _getLiveActivityData() async {
    // In a real app, this would come from real-time database or WebSocket
    return LiveActivityData(
      usersOnline: 289,
      activeConversations: 156,
      ongoingCalls: 23,
      messagesPerMinute: 45,
      filesUploaded: 12,
      announcementsPublished: 3,
      pollsCreated: 2,
      recentActivities: [],
      currentUsers: 2345,
      activeCalls: 67,
      activeSessions: 1890,
      engagementRate: 4.2,
    );
  }

  // Recent Activities
  Future<List<ActivityEvent>> _getRecentActivities(int limit) async {
    try {
      final snapshot = await _firestore
          .collection('activity_logs')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => ActivityEvent.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting recent activities: $e');
      return [];
    }
  }

  // User Analytics for Period
  Future<List<UserAnalytics>> _getUserAnalyticsForPeriod(
    DateTimeRange dateRange,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('userAnalytics')
          .where('date', isGreaterThanOrEqualTo: _formatDate(dateRange.start))
          .where('date', isLessThanOrEqualTo: _formatDate(dateRange.end))
          .limit(100)
          .get();

      return snapshot.docs
          .map((doc) => UserAnalytics.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting user analytics: $e');
      return [];
    }
  }

  // Team Analytics for Period
  Future<List<TeamAnalytics>> _getTeamAnalyticsForPeriod(
    DateTimeRange dateRange,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('teamAnalytics')
          .where('date', isGreaterThanOrEqualTo: _formatDate(dateRange.start))
          .where('date', isLessThanOrEqualTo: _formatDate(dateRange.end))
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) => TeamAnalytics.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting team analytics: $e');
      return [];
    }
  }

  // Performance Metrics for Period
  Future<List<PerformanceMetrics>> _getPerformanceMetricsForPeriod(
    DateTimeRange dateRange,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('performance_metrics')
          .where('timestamp', isGreaterThanOrEqualTo: dateRange.start)
          .where('timestamp', isLessThanOrEqualTo: dateRange.end)
          .limit(100)
          .get();

      return snapshot.docs
          .map((doc) => PerformanceMetrics.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting performance metrics: $e');
      return [];
    }
  }

  // Heatmap Data
  Future<Map<String, List<int>>> _getHeatMapData() async {
    final snapshot = await _firestore
        .collection('analytics')
        .doc('activity_heatmap')
        .get();

    if (snapshot.exists) {
      final data = snapshot.data()!;
      return _convertToHeatMapFormat(data);
    }

    return _generateMockHeatMapData();
  }

  Map<String, List<int>> _convertToHeatMapFormat(Map<String, dynamic> data) {
    final heatMap = <String, List<int>>{};
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];

    for (final day in days) {
      final dayData = data[day] as Map<String, dynamic>? ?? {};
      final hours = List<int>.filled(24, 0);

      for (int hour = 0; hour < 24; hour++) {
        final hourKey = '$hour:00';
        hours[hour] = (dayData[hourKey] as int?) ?? 0;
      }

      heatMap[day] = hours;
    }

    return heatMap;
  }

  Map<String, List<int>> _generateMockHeatMapData() {
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final heatMap = <String, List<int>>{};

    for (final day in days) {
      final hours = List<int>.generate(24, (hour) {
        // Peak hours: 9-11 AM and 2-4 PM
        if ((hour >= 9 && hour <= 11) || (hour >= 14 && hour <= 16)) {
          return 50 + (hour * 3) % 30; // Random-ish values between 50-80
        } else if (hour >= 8 && hour <= 17) {
          return 20 + (hour * 2) % 20; // Random-ish values between 20-40
        } else {
          return 5 + (hour % 10); // Low activity during off-hours
        }
      });
      heatMap[day] = hours;
    }

    return heatMap;
  }

  // Mock data generators
  List<TimeSeriesPoint> _generateMockDailyGrowth(DateTimeRange dateRange) {
    final points = <TimeSeriesPoint>[];
    DateTime current = dateRange.start;
    int value = 12000;

    while (current.isBefore(dateRange.end)) {
      value += (value * 0.01).round(); // 1% daily growth
      points.add(
        TimeSeriesPoint(date: current, value: value, percentageChange: 1.0),
      );
      current = current.add(const Duration(days: 1));
    }

    return points;
  }

  List<CohortData> _generateMockCohortAnalysis() {
    return [
      CohortData(
        cohortId: '2024-01',
        signupDate: DateTime(2024, 1, 1),
        retentionRates: {'1': 65.3, '7': 42.1, '30': 28.7},
        totalUsers: 1200,
        lifetimeValue: 145.67,
      ),
      CohortData(
        cohortId: '2024-02',
        signupDate: DateTime(2024, 2, 1),
        retentionRates: {'1': 67.8, '7': 44.3, '30': 30.2},
        totalUsers: 1350,
        lifetimeValue: 152.34,
      ),
    ];
  }

  List<RetentionCohort> _generateMockRetentionCohorts() {
    return [
      RetentionCohort(
        period: 'January 2024',
        signups: 1200,
        retentionByDay: {1: 65.3, 7: 42.1, 30: 28.7},
        lifetimeValue: 145.67,
        id: 'jan_2024',
        totalUsers: 1200,
        cohortId: 'cohort_jan_2024',
      ),
      RetentionCohort(
        period: 'February 2024',
        signups: 1350,
        retentionByDay: {1: 67.8, 7: 44.3, 30: 30.2},
        lifetimeValue: 152.34,
        id: 'feb_2024',
        totalUsers: 1350,
        cohortId: 'cohort_feb_2024',
      ),
    ];
  }

  // Your existing methods (keeping all your original functionality)
  Future<void> trackUserSession({
    required String userId,
    required DateTime startTime,
    required DateTime endTime,
    required String platform,
    required String appVersion,
  }) async {
    final session = UserSession(
      startTime: startTime,
      endTime: endTime,
      platform: platform,
      appVersion: appVersion,
    );

    // Store in Firestore
    await _firestore
        .collection('userSessions')
        .doc('${userId}_${startTime.millisecondsSinceEpoch}')
        .set(session.toMap());

    // Track in Firebase Analytics
    await _firebaseAnalytics.logEvent(
      name: 'user_session',
      parameters: {
        'user_id': userId,
        'session_duration': session.duration.inMinutes,
        'platform': platform,
        'app_version': appVersion,
      },
    );
  }

  void trackEvent({
    required String eventName,
    Map<String, dynamic>? parameters,
  }) {
    // Firebase Analytics
    _firebaseAnalytics.logEvent(
      name: eventName,
      parameters: parameters?.cast<String, Object>(),
    );

    // Print for debugging
    print('Analytics Event: $eventName, Parameters: $parameters');
  }

  Future<void> trackMessageSent({
    required String userId,
    required String messageType,
    required int messageLength,
    required String chatType,
  }) async {
    await _updateUserAnalytics(
      userId,
      (analytics) =>
          analytics.copyWith(messagesSent: analytics.messagesSent + 1),
    );

    await _firebaseAnalytics.logEvent(
      name: 'message_sent',
      parameters: {
        'user_id': userId,
        'message_type': messageType,
        'message_length': messageLength,
        'chat_type': chatType,
      },
    );
  }

  Future<void> trackCallStarted({
    required String userId,
    required CallType callType,
    required int participantCount,
  }) async {
    await _updateUserAnalytics(
      userId,
      (analytics) => analytics.copyWith(callsMade: analytics.callsMade + 1),
    );

    await _firebaseAnalytics.logEvent(
      name: 'call_started',
      parameters: {
        'user_id': userId,
        'call_type': callType.toString(),
        'participant_count': participantCount,
      },
    );
  }

  Future<void> trackCallEnded({
    required String userId,
    required CallType callType,
    required int participantCount,
    required Duration callDuration,
    required String endReason,
  }) async {
    await _firebaseAnalytics.logEvent(
      name: 'call_ended',
      parameters: {
        'user_id': userId,
        'call_type': callType.toString(),
        'participant_count': participantCount,
        'call_duration_minutes': callDuration.inMinutes,
        'end_reason': endReason,
      },
    );
  }

  Future<void> trackFileUpload({
    required String userId,
    required String fileType,
    required int fileSize,
    required String uploadTime,
  }) async {
    await _updateUserAnalytics(
      userId,
      (analytics) => analytics.copyWith(filesShared: analytics.filesShared + 1),
    );

    await _firebaseAnalytics.logEvent(
      name: 'file_uploaded',
      parameters: {
        'user_id': userId,
        'file_type': fileType,
        'file_size': fileSize,
        'upload_time': uploadTime,
      },
    );
  }

  Future<void> trackFeatureUsage({
    required String userId,
    required String featureName,
    required Duration usageDuration,
    Map<String, dynamic>? additionalParams,
  }) async {
    await _updateUserAnalytics(userId, (analytics) {
      final featureUsage = Map<String, int>.from(analytics.featureUsage);
      featureUsage[featureName] = (featureUsage[featureName] ?? 0) + 1;
      return analytics.copyWith(featureUsage: featureUsage);
    });

    // Create params with explicit type
    final Map<String, Object?> params = {
      'user_id': userId,
      'feature_name': featureName,
      'usage_duration_seconds': usageDuration.inSeconds,
    };

    // Add additional params if they exist
    if (additionalParams != null) {
      params.addAll(additionalParams.cast<String, Object?>());
    }

    await _firebaseAnalytics.logEvent(
      name: 'feature_usage',
      parameters: params.cast<String, Object>(),
    );
  }

  Future<void> trackError({
    required String userId,
    required String errorType,
    required String errorMessage,
    required String screenName,
    required StackTrace stackTrace,
  }) async {
    await _firebaseAnalytics.logEvent(
      name: 'error_occurred',
      parameters: {
        'user_id': userId,
        'error_type': errorType,
        'error_message': errorMessage,
        'screen_name': screenName,
        'stack_trace': stackTrace.toString(),
      },
    );
  }

  Future<void> trackAppOpened({
    required String userId,
    required String platform,
    required String appVersion,
  }) async {
    await _firebaseAnalytics.logEvent(
      name: 'app_opened',
      parameters: {
        'user_id': userId,
        'platform': platform,
        'app_version': appVersion,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  Future<void> trackAppBackgrounded({
    required String userId,
    required Duration sessionDuration,
  }) async {
    await _firebaseAnalytics.logEvent(
      name: 'app_backgrounded',
      parameters: {
        'user_id': userId,
        'session_duration_seconds': sessionDuration.inSeconds,
      },
    );
  }

  Future<UserAnalytics> getUserAnalytics(String userId, DateTime date) async {
    final doc = await _firestore
        .collection('userAnalytics')
        .doc('${userId}_${_formatDate(date)}')
        .get();

    if (doc.exists) {
      return UserAnalytics.fromMap(doc.data()!);
    }

    return UserAnalytics(userId: userId, date: date);
  }

  Stream<UserAnalytics> getUserAnalyticsStream(String userId, DateTime date) {
    return _firestore
        .collection('userAnalytics')
        .doc('${userId}_${_formatDate(date)}')
        .snapshots()
        .map(
          (snapshot) => snapshot.exists
              ? UserAnalytics.fromMap(snapshot.data()!)
              : UserAnalytics(userId: userId, date: date),
        );
  }

  Future<TeamAnalytics> getTeamAnalytics(String teamId, DateTime date) async {
    final doc = await _firestore
        .collection('teamAnalytics')
        .doc('${teamId}_${_formatDate(date)}')
        .get();

    if (doc.exists) {
      return TeamAnalytics.fromMap(doc.data()!);
    }

    return TeamAnalytics(teamId: teamId, date: date);
  }

  Future<void> updateTeamAnalytics(
    String teamId,
    TeamAnalytics analytics,
  ) async {
    await _firestore
        .collection('teamAnalytics')
        .doc('${teamId}_${_formatDate(analytics.date)}')
        .set(analytics.toMap());
  }

  Future<void> _updateUserAnalytics(
    String userId,
    UserAnalytics Function(UserAnalytics) update,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final currentAnalytics = await getUserAnalytics(userId, today);
    final updatedAnalytics = update(currentAnalytics);

    await _firestore
        .collection('userAnalytics')
        .doc('${userId}_${_formatDate(today)}')
        .set(updatedAnalytics.toMap());
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  // User identification for analytics
  Future<void> identifyUser(UserModel user) async {
    await _firebaseAnalytics.setUserId(id: user.id);

    await _firebaseAnalytics.setUserProperty(
      name: 'department',
      value: user.department,
    );

    await _firebaseAnalytics.setUserProperty(
      name: 'position',
      value: user.position,
    );

    await _firebaseAnalytics.setUserProperty(
      name: 'teams',
      value: user.teams.join(','),
    );
  }

  // Clear user identification (on logout)
  Future<void> clearUserIdentification() async {
    await _firebaseAnalytics.setUserId(id: null);
    await _firebaseAnalytics.setUserProperty(name: 'department', value: null);
    await _firebaseAnalytics.setUserProperty(name: 'position', value: null);
    await _firebaseAnalytics.setUserProperty(name: 'teams', value: null);
  }

  // Track screen views
  Future<void> trackScreenView({
    required String screenName,
    required String userId,
    Map<String, dynamic>? additionalParams,
  }) async {
    await _firebaseAnalytics.logEvent(
      name: 'screen_view',
      parameters: {
        'screen_name': screenName,
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
        ...?additionalParams,
      },
    );
  }

  // Get analytics summary for dashboard
  Future<Map<String, dynamic>> getAnalyticsSummary({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final userSessions = await _firestore
        .collection('userSessions')
        .where('userId', isEqualTo: userId)
        .where('startTime', isGreaterThanOrEqualTo: startDate)
        .where('startTime', isLessThanOrEqualTo: endDate)
        .get();

    final userAnalytics = await _firestore
        .collection('userAnalytics')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: _formatDate(startDate))
        .where('date', isLessThanOrEqualTo: _formatDate(endDate))
        .get();

    int totalSessions = userSessions.docs.length;
    int totalMessages = 0;
    int totalCalls = 0;
    int totalFiles = 0;
    int totalSessionMinutes = 0;

    for (final doc in userSessions.docs) {
      final session = UserSession.fromMap(doc.data());
      totalSessionMinutes += session.duration.inMinutes;
    }

    for (final doc in userAnalytics.docs) {
      final analytics = UserAnalytics.fromMap(doc.data());
      totalMessages += analytics.messagesSent;
      totalCalls += analytics.callsMade;
      totalFiles += analytics.filesShared;
    }

    return {
      'total_sessions': totalSessions,
      'total_messages': totalMessages,
      'total_calls': totalCalls,
      'total_files': totalFiles,
      'total_session_minutes': totalSessionMinutes,
      'average_session_minutes': totalSessions > 0
          ? totalSessionMinutes / totalSessions
          : 0,
    };
  }
}
