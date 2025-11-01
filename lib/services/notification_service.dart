import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // Request permission
    await _firebaseMessaging.requestPermission();

    // Initialize local notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _flutterLocalNotificationsPlugin.initialize(settings);

    // Handle background messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
  }

  Future<void> initializeUserNotifications(String userId) async {
    // Subscribe to user-specific topics
    await _firebaseMessaging.subscribeToTopic('user_$userId');

    // Get device token
    final String? token = await _firebaseMessaging.getToken();
    print('FCM Token: $token');
  }

  Future<void> clearUserNotifications(String userId) async {
    await _firebaseMessaging.unsubscribeFromTopic('user_$userId');
  }

  void _handleForegroundMessage(RemoteMessage message) {
    // Show local notification when app is in foreground
    _showLocalNotification(message);
  }

  void _handleBackgroundMessage(RemoteMessage message) {
    // Handle when app is opened from background
    print('App opened from background: ${message.data}');
  }

  Future<void> sendCallNotification({
    required String targetUserId,
    required String callerName,

    required String callId,
    required String channelName,
  }) async {
    try {
      print('Sending call notification to: $targetUserId');
      print('Call from: $callerName');

      print('Call ID: $callId');
      print('Channel: $channelName');

      // TODO: Implement actual notification logic here
      // For now, it just prints to console
    } catch (e) {
      print('Error in sendCallNotification: $e');
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'enterprise_channel',
          'Enterprise Notifications',
          channelDescription: 'Notifications for enterprise communication',
          importance: Importance.high,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      message.notification?.title ?? 'New Message',
      message.notification?.body ?? 'You have a new message',
      details,
    );
  }
}
