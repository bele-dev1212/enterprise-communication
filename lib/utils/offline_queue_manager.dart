import 'package:enterprise_communication_pro/services/connectivity_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class OfflineQueueManager {
  static const String _queueKey = 'offline_message_queue';
  static const String maxRetriesKey = 'offline_max_retries';

  final SharedPreferences _prefs;
  final ConnectivityService _connectivityService;

  // Callback for when messages are sent successfully
  Function(List<Map<String, dynamic>>)? onMessagesSent;
  Function(String, dynamic)? onMessageFailed;

  // Queue processing
  bool _isProcessing = false;
  int _maxRetries = 3;

  OfflineQueueManager(this._prefs, this._connectivityService) {
    _initialize();
  }

  static get instance => null;

  void _initialize() {
    // Listen for connectivity changes to process queue
    _connectivityService.addConnectionListener(_handleConnectionChange);
  }

  // 🔧 NEW: Initialize without parameters for dependency injection
  static Future<OfflineQueueManager> initialize({
    required SharedPreferences prefs,
    required ConnectivityService connectivityService,
  }) async {
    return OfflineQueueManager(prefs, connectivityService);
  }

  // ========== QUEUE MANAGEMENT ==========

  /// Add message to offline queue
  Future<void> addToQueue({
    required String type, // 'message', 'file', 'reaction'
    required Map<String, dynamic> data,
    required String chatRoomId,
    int retryCount = 0,
  }) async {
    final queueItem = {
      'id': '${DateTime.now().millisecondsSinceEpoch}_${_generateRandomId()}',
      'type': type,
      'data': data,
      'chatRoomId': chatRoomId,
      'timestamp': DateTime.now().toIso8601String(),
      'retryCount': retryCount,
      'status': 'pending',
    };

    final queue = await getQueue();
    queue.add(queueItem);

    await _saveQueue(queue);
    print('📦 Added to offline queue: $type');

    // Try to process immediately if online
    if (_connectivityService.isConnected) {
      processQueue();
    }
  }

  static Future<int> getQueueCount() async {
    // Logic to get the count of the offline queue
    int count = 0;
    // Retrieve count from local storage or queue
    return count;
  }

  /// Get all queued items
  Future<List<Map<String, dynamic>>> getQueue() async {
    final queueJson = _prefs.getString(_queueKey);
    if (queueJson == null) return [];

    try {
      final List<dynamic> list = json.decode(queueJson);
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error parsing queue: $e');
      return [];
    }
  }

  /// Process the offline queue
  Future<void> processQueue() async {
    if (_isProcessing) return;

    _isProcessing = true;
    final queue = await getQueue();

    if (queue.isEmpty) {
      _isProcessing = false;
      return;
    }

    print('🔄 Processing offline queue: ${queue.length} items');

    final successfulItems = [];
    final failedItems = [];

    for (final item in queue) {
      if (item['status'] == 'sent') continue;

      try {
        final success = await _processQueueItem(item);

        if (success) {
          successfulItems.add(item);
          item['status'] = 'sent';
          item['sentAt'] = DateTime.now().toIso8601String();
        } else {
          final retryCount = (item['retryCount'] as int) + 1;

          if (retryCount >= _maxRetries) {
            item['status'] = 'failed';
            item['lastError'] = 'Max retries exceeded';
            failedItems.add(item);

            // Notify about failure
            onMessageFailed?.call(item['id'], 'Max retries exceeded');
          } else {
            item['retryCount'] = retryCount;
            failedItems.add(item);
          }
        }
      } catch (e) {
        print('Error processing queue item: $e');
        failedItems.add(item);

        // Notify about failure
        onMessageFailed?.call(item['id'], e.toString());
      }

      // Small delay between processing items
      await Future.delayed(const Duration(milliseconds: 100));
    }

    // Update queue with new statuses
    await _saveQueue([...successfulItems, ...failedItems]);

    // Notify about successful sends
    if (successfulItems.isNotEmpty) {
      onMessagesSent?.call(successfulItems.cast<Map<String, dynamic>>());
      print('✅ Successfully sent ${successfulItems.length} queued messages');
    }

    _isProcessing = false;
  }

  /// Process individual queue item
  Future<bool> _processQueueItem(Map<String, dynamic> item) async {
    try {
      switch (item['type']) {
        case 'message':
          return await _sendQueuedMessage(item);
        case 'file':
          return await _sendQueuedFile(item);
        case 'reaction':
          return await _sendQueuedReaction(item);
        default:
          return false;
      }
    } catch (e) {
      print('Failed to process queue item ${item['id']}: $e');
      return false;
    }
  }

  Future<bool> _sendQueuedMessage(Map<String, dynamic> item) async {
    await Future.delayed(const Duration(milliseconds: 200));

    return true;
  }

  Future<bool> _sendQueuedFile(Map<String, dynamic> item) async {
    // TODO: Integrate with your FileService
    await Future.delayed(const Duration(milliseconds: 500));
    return true; // Simulate success
  }

  Future<bool> _sendQueuedReaction(Map<String, dynamic> item) async {
    // TODO: Integrate with your ChatService reactions
    await Future.delayed(const Duration(milliseconds: 100));
    return true; // Simulate success
  }

  // ========== QUEUE MAINTENANCE ==========

  /// Remove item from queue
  Future<void> removeFromQueue(String itemId) async {
    final queue = await getQueue();
    queue.removeWhere((item) => item['id'] == itemId);
    await _saveQueue(queue);
  }

  /// Clear entire queue
  // Remove 'static' keyword
  Future<void> clearQueue() async {
    await _prefs.remove(_queueKey);
    print('🗑️ Offline queue cleared');
  }

  Future<Map<String, dynamic>> getQueueStats() async {
    final queue = await getQueue();
    final pending = queue.where((item) => item['status'] == 'pending').length;
    final failed = queue.where((item) => item['status'] == 'failed').length;
    final sent = queue.where((item) => item['status'] == 'sent').length;

    return {
      'total': queue.length,
      'pending': pending,
      'failed': failed,
      'sent': sent,
    };
  }

  static Future<List<Map<String, dynamic>>> getQueuedMessages() async {
    // Implement logic to fetch queued offline messages from storage
    return <Map<String, dynamic>>[];
  }

  static Future<void> removeMessage(String messageId) async {
    // Implement logic to remove the message from the offline queue by messageId
  }
  static Future<void> addMessage(Map<String, dynamic> message) async {
    // Your implementation here
  }
  // ========== CONNECTIVITY HANDLING ==========

  void _handleConnectionChange(bool isConnected) {
    if (isConnected) {
      print('🌐 Back online - processing queued messages');
      processQueue();
    } else {
      print('📴 Offline - messages will be queued');
    }
  }

  // ========== UTILITY METHODS ==========

  Future<void> _saveQueue(List<Map<String, dynamic>> queue) async {
    await _prefs.setString(_queueKey, json.encode(queue));
  }

  String _generateRandomId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  // 🔧 NEW: Cleanup method
  Future<void> cleanup() async {
    _connectivityService.removeConnectionListener(_handleConnectionChange);
    _isProcessing = false;
  }

  // 🔧 NEW: For logout - clear user-specific queue
  Future<void> clearUserQueue(String userId) async {
    final queue = await getQueue();
    final userQueue = queue
        .where((item) => item['data']?['senderId'] == userId)
        .toList();

    for (final item in userQueue) {
      queue.remove(item);
    }

    await _saveQueue(queue);
    print('👤 Cleared queue for user: $userId');
  }

  void dispose() {
    _connectivityService.removeConnectionListener(_handleConnectionChange);
  }
}
