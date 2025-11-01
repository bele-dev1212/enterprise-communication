import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screenshot/screenshot.dart';

// Callback type for screenshot actions
typedef ScreenshotCallback = void Function(String imagePath);

class ScreenshotManager {
  static final ScreenshotManager _instance = ScreenshotManager._internal();
  factory ScreenshotManager() => _instance;
  ScreenshotManager._internal();

  final ScreenshotController _screenshotController = ScreenshotController();
  final StreamController<String> _screenshotTakenController =
      StreamController<String>.broadcast();

  static List<ScreenshotCallback> _callbacks = [];

  /// Get stream of taken screenshots
  Stream<String> get screenshotTakenStream => _screenshotTakenController.stream;

  /// Take a screenshot of the entire screen
  Future<Uint8List?> takeFullScreenshot() async {
    try {
      return await _screenshotController.capture();
    } catch (e) {
      debugPrint('Error taking full screenshot: $e');
      return null;
    }
  }

  /// Take a screenshot of a specific widget
  Future<Uint8List?> takeWidgetScreenshot(GlobalKey key) async {
    try {
      return await _screenshotController.captureFromWidget(
        _buildScreenshotWidget(key),
        pixelRatio: 2.0, // Higher quality
        delay: const Duration(milliseconds: 200),
      );
    } catch (e) {
      debugPrint('Error taking widget screenshot: $e');
      return null;
    }
  }

  /// Build widget for screenshot capture
  Widget _buildScreenshotWidget(GlobalKey key) {
    return RepaintBoundary(
      key: key,
      child: Container(
        padding: EdgeInsets.all(16),
        margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('John Doe', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text(
              'This is an important message that needs to be screenshotted.',
            ),
            SizedBox(height: 8),
            Text('2:30 PM', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  /// Take screenshot and save to gallery
  Future<bool> takeAndSaveScreenshot({
    String filename = 'screenshot',
    bool notifyCallbacks = true,
  }) async {
    try {
      final bytes = await takeFullScreenshot();
      if (bytes == null) return false;

      return await saveAndNotifyScreenshot(bytes, filename, notifyCallbacks);
    } catch (e) {
      debugPrint('Error taking and saving screenshot: $e');
      return false;
    }
  }

  /// Take widget screenshot and save to gallery
  Future<bool> takeWidgetAndSaveScreenshot({
    required GlobalKey key,
    String filename = 'widget_screenshot',
    bool notifyCallbacks = true,
  }) async {
    try {
      final bytes = await takeWidgetScreenshot(key);
      if (bytes == null) return false;

      return await saveAndNotifyScreenshot(bytes, filename, notifyCallbacks);
    } catch (e) {
      debugPrint('Error taking widget screenshot: $e');
      return false;
    }
  }

  /// Save screenshot to gallery and notify
  Future<bool> saveAndNotifyScreenshot(
    Uint8List imageBytes,
    String filename,
    bool notifyCallbacks,
  ) async {
    try {
      // Request permission if needed
      if (Platform.isAndroid) {
        final status = await Permission.storage.status;
        if (!status.isGranted) {
          await Permission.storage.request();
        }
      } else if (Platform.isIOS) {
        final status = await Permission.photos.status;
        if (!status.isGranted) {
          await Permission.photos.request();
        }
      }

      // Request photo manager permission
      final PermissionState state =
          await PhotoManager.requestPermissionExtend();
      if (!state.hasAccess) {
        debugPrint('Photo library permission denied');
        return false;
      }

      // Save image to gallery using PhotoManager
      final result = await PhotoManager.editor.saveImage(
        imageBytes,
        title: filename.contains('.') ? filename : '$filename.jpg',
        filename: '',
      );

      // Get the file path
      final file = await result.file;
      final imagePath = file?.path;

      if (imagePath != null) {
        // Notify about the saved screenshot
        if (notifyCallbacks) {
          _notifyScreenshotTaken(imagePath);
        }
        _screenshotTakenController.add(imagePath);
        return true;
      }

      // If we can't get the path, still consider it success but use asset ID
      if (notifyCallbacks) {
        _notifyScreenshotTaken(result.id);
      }
      _screenshotTakenController.add(result.id);
      return true;
    } catch (e) {
      debugPrint('Error saving screenshot: $e');
      return false;
    }
  }

  /// Take screenshot of specific chat message
  Future<bool> takeMessageScreenshot({
    required GlobalKey messageKey,
    required String chatRoomId,
    required String messageId,
  }) async {
    try {
      final bytes = await takeWidgetScreenshot(messageKey);
      if (bytes == null) return false;

      final filename =
          'chat_${chatRoomId}_message_${messageId}_${DateTime.now().millisecondsSinceEpoch}';

      return await saveAndNotifyScreenshot(bytes, filename, true);
    } catch (e) {
      debugPrint('Error taking message screenshot: $e');
      return false;
    }
  }

  /// Take screenshot of entire chat screen
  Future<bool> takeChatScreenshot({
    required String chatRoomId,
    String filenamePrefix = 'chat',
  }) async {
    try {
      final bytes = await takeFullScreenshot();
      if (bytes == null) return false;

      final filename =
          '${filenamePrefix}_${chatRoomId}_${DateTime.now().millisecondsSinceEpoch}';

      return await saveAndNotifyScreenshot(bytes, filename, true);
    } catch (e) {
      debugPrint('Error taking chat screenshot: $e');
      return false;
    }
  }

  /// Notify all callbacks about taken screenshot
  static void _notifyScreenshotTaken(String imagePath) {
    for (final callback in _callbacks) {
      try {
        callback(imagePath);
      } catch (e) {
        debugPrint('Error in screenshot callback: $e');
      }
    }
  }

  /// Add a callback for screenshot actions
  static void addCallback(ScreenshotCallback callback) {
    _callbacks.add(callback);
  }

  /// Remove a callback
  static void removeCallback(ScreenshotCallback callback) {
    _callbacks.remove(callback);
  }

  /// Clear all callbacks
  static void clearCallbacks() {
    _callbacks.clear();
  }

  /// Get screenshot controller for direct usage
  ScreenshotController get controller => _screenshotController;

  /// Capture screenshot with custom parameters
  Future<Uint8List?> captureWithParams({
    double pixelRatio = 2.0,
    Duration delay = const Duration(milliseconds: 100),
    Widget? child,
  }) async {
    try {
      if (child != null) {
        return await _screenshotController.captureFromWidget(
          child,
          pixelRatio: pixelRatio,
          delay: delay,
        );
      } else {
        return await _screenshotController.capture(
          pixelRatio: pixelRatio,
          delay: delay,
        );
      }
    } catch (e) {
      debugPrint('Error capturing screenshot with params: $e');
      return null;
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _screenshotTakenController.close();
    clearCallbacks();
  }
}

// Screenshot result with metadata
class ScreenshotResult {
  final String imagePath;
  final DateTime takenAt;
  final String? context;
  final Map<String, dynamic> metadata;

  ScreenshotResult({
    required this.imagePath,
    required this.takenAt,
    this.context,
    this.metadata = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'imagePath': imagePath,
      'takenAt': takenAt.millisecondsSinceEpoch,
      'context': context,
      'metadata': metadata,
    };
  }

  factory ScreenshotResult.fromMap(Map<String, dynamic> map) {
    return ScreenshotResult(
      imagePath: map['imagePath'],
      takenAt: DateTime.fromMillisecondsSinceEpoch(map['takenAt']),
      context: map['context'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }
}

// Screenshot manager for chat application
class ChatScreenshotManager {
  final ScreenshotManager _screenshotManager = ScreenshotManager();
  final Map<String, List<ScreenshotResult>> _screenshotHistory = {};
  final Map<String, List<ScreenshotCallback>> _roomCallbacks = {};

  /// Take screenshot of a specific message
  Future<bool> takeMessageScreenshot({
    required GlobalKey messageKey,
    required String chatRoomId,
    required String messageId,
    required String messageContent,
  }) async {
    final success = await _screenshotManager.takeMessageScreenshot(
      messageKey: messageKey,
      chatRoomId: chatRoomId,
      messageId: messageId,
    );

    if (success) {
      _addToHistory(chatRoomId, messageId, messageContent);
      _notifyRoomCallbacks(chatRoomId);
    }

    return success;
  }

  /// Take screenshot of entire chat room
  Future<bool> takeChatRoomScreenshot({
    required String chatRoomId,
    required String chatRoomName,
  }) async {
    final success = await _screenshotManager.takeChatScreenshot(
      chatRoomId: chatRoomId,
      filenamePrefix: 'chat_room',
    );

    if (success) {
      _addToHistory(chatRoomId, 'full_chat', chatRoomName);
      _notifyRoomCallbacks(chatRoomId);
    }

    return success;
  }

  /// Add screenshot to history
  void _addToHistory(String chatRoomId, String messageId, String content) {
    if (!_screenshotHistory.containsKey(chatRoomId)) {
      _screenshotHistory[chatRoomId] = [];
    }

    final result = ScreenshotResult(
      imagePath: 'chat_${chatRoomId}_${DateTime.now().millisecondsSinceEpoch}',
      takenAt: DateTime.now(),
      context: 'message_$messageId',
      metadata: {
        'chatRoomId': chatRoomId,
        'messageId': messageId,
        'contentPreview': content.length > 50
            ? '${content.substring(0, 50)}...'
            : content,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    );

    _screenshotHistory[chatRoomId]!.add(result);

    // Keep only last 20 screenshots per room
    if (_screenshotHistory[chatRoomId]!.length > 20) {
      _screenshotHistory[chatRoomId]!.removeAt(0);
    }
  }

  /// Notify room-specific callbacks
  void _notifyRoomCallbacks(String chatRoomId) {
    final callbacks = _roomCallbacks[chatRoomId] ?? [];
    for (final callback in callbacks) {
      try {
        callback('screenshot_taken_$chatRoomId');
      } catch (e) {
        debugPrint('Error in room screenshot callback: $e');
      }
    }
  }

  /// Register callback for specific chat room
  void registerRoomCallback(String chatRoomId, ScreenshotCallback callback) {
    if (!_roomCallbacks.containsKey(chatRoomId)) {
      _roomCallbacks[chatRoomId] = [];
    }
    _roomCallbacks[chatRoomId]!.add(callback);
  }

  /// Unregister callback for chat room
  void unregisterRoomCallback(String chatRoomId, ScreenshotCallback callback) {
    _roomCallbacks[chatRoomId]?.remove(callback);
  }

  /// Get screenshot history for a room
  List<ScreenshotResult> getScreenshotHistory(String chatRoomId) {
    return _screenshotHistory[chatRoomId] ?? [];
  }

  /// Clear screenshot history for a room
  void clearScreenshotHistory(String chatRoomId) {
    _screenshotHistory[chatRoomId]?.clear();
  }

  /// Get screenshot manager instance
  ScreenshotManager get screenshotManager => _screenshotManager;

  /// Dispose all resources
  Future<void> dispose() async {
    await _screenshotManager.dispose();
    _roomCallbacks.clear();
    _screenshotHistory.clear();
  }
}

// Usage example widget
class ScreenshotExample extends StatefulWidget {
  @override
  _ScreenshotExampleState createState() => _ScreenshotExampleState();
}

class _ScreenshotExampleState extends State<ScreenshotExample> {
  final ChatScreenshotManager _chatScreenshotManager = ChatScreenshotManager();
  final GlobalKey _messageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _setupScreenshotCallbacks();
  }

  void _setupScreenshotCallbacks() {
    // Global callback for all screenshots
    ScreenshotManager.addCallback((imagePath) {
      print('Screenshot taken and saved: $imagePath');
      // Handle screenshot notification
    });

    // Room-specific callback
    _chatScreenshotManager.registerRoomCallback('room_123', (imagePath) {
      print('Screenshot taken in room 123: $imagePath');
      // Update UI or send notification
    });
  }

  void _takeMessageScreenshot() async {
    final success = await _chatScreenshotManager.takeMessageScreenshot(
      messageKey: _messageKey,
      chatRoomId: 'room_123',
      messageId: 'msg_456',
      messageContent: 'Hello, this is a message!',
    );

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Message screenshot saved!')));
    }
  }

  void _takeChatScreenshot() async {
    final success = await _chatScreenshotManager.takeChatRoomScreenshot(
      chatRoomId: 'room_123',
      chatRoomName: 'General Chat',
    );

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Chat screenshot saved!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Screenshot Demo')),
      body: Column(
        children: [
          RepaintBoundary(
            key: _messageKey,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('This is a chat message that can be screenshotted'),
              ),
            ),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: _takeMessageScreenshot,
            child: Text('Take Message Screenshot'),
          ),
          ElevatedButton(
            onPressed: _takeChatScreenshot,
            child: Text('Take Chat Screenshot'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _chatScreenshotManager.dispose();
    super.dispose();
  }
}
