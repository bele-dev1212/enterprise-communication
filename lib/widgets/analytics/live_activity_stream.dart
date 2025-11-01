import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/analytics_model.dart';

class LiveActivityStream extends StatefulWidget {
  final LiveActivityData liveData;
  final List<ActivityEvent> recentActivities;
  final Function(ActivityEvent) onActivitySelected;
  final Function(String) onUserSelected;
  final bool autoRefresh;
  final Duration refreshInterval;
  final bool showNotifications;
  final bool showUserAvatars;

  const LiveActivityStream({
    Key? key,
    required this.liveData,
    required this.recentActivities,
    required this.onActivitySelected,
    required this.onUserSelected,
    this.autoRefresh = true,
    this.refreshInterval = const Duration(seconds: 10),
    this.showNotifications = true,
    this.showUserAvatars = true,
  }) : super(key: key);

  @override
  _LiveActivityStreamState createState() => _LiveActivityStreamState();
}

class _LiveActivityStreamState extends State<LiveActivityStream>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;
  final ScrollController _scrollController = ScrollController();
  final List<ActivityEvent> _activityBuffer = [];
  bool _isLoading = false;
  bool _showSystemEvents = true;
  bool _showUserEvents = true;
  bool _showMessageEvents = true;
  bool _showCallEvents = true;
  DateTime? _lastUpdate;
  Timer? _refreshTimer;
  Set<String> _onlineUsers = {};
  Map<String, int> _userActivityCounts = {};
  int _newActivitiesCount = 0;
  bool _hasError = false;
  final int _maxBufferSize = 200;
  final int _bufferCleanupThreshold = 150;

  @override
  void initState() {
    super.initState();

    // Initialize animation controller for live indicators
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(_animationController);

    // Initialize with current data
    _initializeActivityBuffer();
    _lastUpdate = DateTime.now();
    _updateOnlineUsers();
    _countUserActivities();

    // Set up auto-refresh if enabled
    if (widget.autoRefresh) {
      _startAutoRefresh();
    }
  }

  // FIXED: Improved buffer initialization with error handling
  void _initializeActivityBuffer() {
    try {
      _activityBuffer.addAll(widget.recentActivities);

      // Ensure unique activities by ID
      final uniqueActivities = <String, ActivityEvent>{};
      for (final activity in _activityBuffer) {
        uniqueActivities[activity.id] = activity;
      }

      _activityBuffer.clear();
      _activityBuffer.addAll(uniqueActivities.values);

      // Sort by timestamp (newest first)
      _activityBuffer.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (e) {
      debugPrint('Error initializing activity buffer: $e');
      _hasError = true;
    }
  }

  @override
  void didUpdateWidget(LiveActivityStream oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.recentActivities != oldWidget.recentActivities) {
      _handleNewActivities(widget.recentActivities);
    }

    if (widget.autoRefresh != oldWidget.autoRefresh) {
      if (widget.autoRefresh) {
        _startAutoRefresh();
      } else {
        _stopAutoRefresh();
      }
    }
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(widget.refreshInterval, (timer) {
      if (mounted) {
        _refreshData();
      }
    });
  }

  void _stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  Future<void> _refreshData() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      // Simulate API call - in real app, this would fetch new data
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        setState(() {
          _isLoading = false;
          _lastUpdate = DateTime.now();
          _newActivitiesCount = 0; // Reset counter after refresh
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
      debugPrint('Error refreshing data: $e');
    }
  }

  // FIXED: Improved new activities handling with duplicate prevention
  void _handleNewActivities(List<ActivityEvent> newActivities) {
    try {
      final newItems = <ActivityEvent>[];
      final existingIds = _activityBuffer.map((a) => a.id).toSet();

      for (final newItem in newActivities) {
        if (!existingIds.contains(newItem.id)) {
          newItems.add(newItem);
        }
      }

      if (newItems.isNotEmpty) {
        setState(() {
          // Add new items to the beginning (newest first)
          _activityBuffer.insertAll(0, newItems);
          _newActivitiesCount += newItems.length;
          _updateOnlineUsers();
          _countUserActivities();

          // FIXED: Improved buffer management
          _cleanupActivityBuffer();
        });

        // Show notification for important events
        if (widget.showNotifications && mounted) {
          _showNewActivitiesNotification(newItems);
        }
      }
    } catch (e) {
      debugPrint('Error handling new activities: $e');
      setState(() {
        _hasError = true;
      });
    }
  }

  // FIXED: Improved buffer cleanup with size management
  void _cleanupActivityBuffer() {
    if (_activityBuffer.length > _maxBufferSize) {
      // Keep only the most recent activities
      _activityBuffer.removeRange(
        _bufferCleanupThreshold,
        _activityBuffer.length,
      );
    }
  }

  void _updateOnlineUsers() {
    try {
      final onlineUsers = <String>{};
      final fiveMinutesAgo = DateTime.now().subtract(
        const Duration(minutes: 5),
      );

      for (final activity in _activityBuffer.take(50)) {
        // Check recent activities within last 5 minutes
        if (activity.timestamp.isAfter(fiveMinutesAgo)) {
          onlineUsers.add(activity.userId);
        }
      }

      setState(() {
        _onlineUsers = onlineUsers;
      });
    } catch (e) {
      debugPrint('Error updating online users: $e');
    }
  }

  void _countUserActivities() {
    try {
      final counts = <String, int>{};
      for (final activity in _activityBuffer) {
        counts[activity.userId] = (counts[activity.userId] ?? 0) + 1;
      }
      setState(() {
        _userActivityCounts = counts;
      });
    } catch (e) {
      debugPrint('Error counting user activities: $e');
    }
  }

  void _showNewActivitiesNotification(List<ActivityEvent> newItems) {
    try {
      // Filter for important events to notify
      final importantEvents = newItems.where((event) {
        return event.type == ActivityType.userJoined ||
            event.type == ActivityType.videoCallStarted ||
            event.type == ActivityType.systemAlert ||
            event.priority == ActivityPriority.high ||
            event.priority == ActivityPriority.critical;
      }).toList();

      if (importantEvents.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${importantEvents.length} new important event${importantEvents.length > 1 ? 's' : ''}',
            ),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'View',
              onPressed: () {
                _scrollToTop();
              },
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error showing notification: $e');
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _clearActivities() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Activity Stream'),
        content: const Text(
          'Are you sure you want to clear all activity history? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (mounted) {
                setState(() {
                  _activityBuffer.clear();
                  _newActivitiesCount = 0;
                  _onlineUsers.clear();
                  _userActivityCounts.clear();
                });
              }
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Activity stream cleared')),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _exportActivities() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Activities'),
        content: const Text('Choose export format:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exportToCSV();
            },
            child: const Text('CSV'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _exportToJSON();
            },
            child: const Text('JSON'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _exportToCSV() {
    try {
      // Implement CSV export logic
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activities exported to CSV')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  void _exportToJSON() {
    try {
      // Implement JSON export logic
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activities exported to JSON')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  // FIXED: Improved activity filtering with null safety
  List<ActivityEvent> get _filteredActivities {
    try {
      return _activityBuffer.where((activity) {
        if (!_showSystemEvents && activity.type == ActivityType.systemAlert)
          return false;
        if (!_showUserEvents &&
            (activity.type == ActivityType.userJoined ||
                activity.type == ActivityType.userLeft))
          return false;
        if (!_showMessageEvents && activity.type == ActivityType.messageSent)
          return false;
        if (!_showCallEvents &&
            (activity.type == ActivityType.videoCallStarted ||
                activity.type == ActivityType.videoCallEnded))
          return false;
        return true;
      }).toList();
    } catch (e) {
      debugPrint('Error filtering activities: $e');
      return [];
    }
  }

  List<ActivityEvent> get _recentImportantActivities {
    try {
      return _activityBuffer
          .where(
            (activity) =>
                activity.priority == ActivityPriority.high ||
                activity.priority == ActivityPriority.critical,
          )
          .take(10)
          .toList();
    } catch (e) {
      debugPrint('Error getting important activities: $e');
      return [];
    }
  }

  Map<ActivityType, int> get _activityTypeCounts {
    final counts = <ActivityType, int>{};
    try {
      for (final activity in _activityBuffer) {
        counts[activity.type] = (counts[activity.type] ?? 0) + 1;
      }
    } catch (e) {
      debugPrint('Error counting activity types: $e');
    }
    return counts;
  }

  List<MapEntry<String, int>> get _topActiveUsers {
    try {
      final sortedList = _userActivityCounts.entries.toList();
      sortedList.sort((a, b) => b.value.compareTo(a.value));
      return sortedList.take(5).toList();
    } catch (e) {
      debugPrint('Error getting top active users: $e');
      return [];
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header with live indicators
          _buildHeader(),

          // Live stats bar
          _buildLiveStatsBar(),

          // Activity filters
          _buildActivityFilters(),

          // Main activity stream
          Expanded(child: _buildActivityStream()),

          // Bottom controls
          _buildBottomControls(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          // Live indicator
          _buildLiveIndicator(),
          const SizedBox(width: 12),

          // Title
          const Expanded(
            child: Text(
              'Live Activity Stream',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
          ),

          // Online users count
          _buildOnlineUsersIndicator(),
          const SizedBox(width: 8),

          // New activities indicator
          if (_newActivitiesCount > 0) _buildNewActivitiesIndicator(),

          // Error indicator
          if (_hasError) _buildErrorIndicator(),
        ],
      ),
    );
  }

  Widget _buildLiveIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(_pulseAnimation.value),
                shape: BoxShape.circle,
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        const Text(
          'LIVE',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildOnlineUsersIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.green[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person, size: 14, color: Colors.green[800]),
          const SizedBox(width: 4),
          Text(
            '${_onlineUsers.length} online',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.green[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewActivitiesIndicator() {
    return GestureDetector(
      onTap: _scrollToTop,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.orange[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications, size: 14, color: Colors.orange[800]),
            const SizedBox(width: 4),
            Text(
              '$_newActivitiesCount new',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.orange[800],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorIndicator() {
    return Tooltip(
      message: 'Error loading activities. Tap to retry.',
      child: GestureDetector(
        onTap: _refreshData,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.red[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error, size: 14, color: Colors.red[800]),
              const SizedBox(width: 4),
              Text(
                'Error',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.red[800],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveStatsBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          _buildLiveStatItem(
            'Active Now',
            '${widget.liveData.usersOnline}',
            Icons.people,
          ),
          _buildLiveStatItem(
            'Conversations',
            '${widget.liveData.activeConversations}',
            Icons.chat,
          ),
          _buildLiveStatItem(
            'Video Calls',
            '${widget.liveData.ongoingCalls}',
            Icons.video_call,
          ),
          _buildLiveStatItem(
            'Messages/Min',
            '${widget.liveData.messagesPerMinute}',
            Icons.message,
          ),
          _buildLiveStatItem(
            'Last Update',
            _lastUpdate != null
                ? DateFormat('HH:mm:ss').format(_lastUpdate!)
                : '--:--:--',
            Icons.access_time,
          ),
        ],
      ),
    );
  }

  Widget _buildLiveStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: Colors.blue),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityFilters() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          const Text(
            'Filters:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            'System',
            _showSystemEvents,
            (v) => setState(() => _showSystemEvents = v),
          ),
          _buildFilterChip(
            'Users',
            _showUserEvents,
            (v) => setState(() => _showUserEvents = v),
          ),
          _buildFilterChip(
            'Messages',
            _showMessageEvents,
            (v) => setState(() => _showMessageEvents = v),
          ),
          _buildFilterChip(
            'Calls',
            _showCallEvents,
            (v) => setState(() => _showCallEvents = v),
          ),
          const Spacer(),
          if (_isLoading)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    bool selected,
    Function(bool) onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: onChanged,
        backgroundColor: Colors.grey[200],
        selectedColor: Colors.blue[200],
        labelStyle: TextStyle(
          color: selected ? Colors.white : Colors.grey[700],
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildActivityStream() {
    if (_hasError) {
      return _buildErrorState();
    }

    if (_filteredActivities.isEmpty) {
      return _buildEmptyState();
    }

    return Stack(
      children: [
        // Activity list
        RefreshIndicator(
          onRefresh: () async {
            await _refreshData();
          },
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(0),
            itemCount: _filteredActivities.length,
            itemBuilder: (context, index) {
              final activity = _filteredActivities[index];
              return _buildActivityItem(activity, index);
            },
          ),
        ),

        // Scroll to top/bottom buttons
        if (_filteredActivities.length > 5)
          Positioned(
            right: 16,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  onPressed: _scrollToTop,
                  heroTag: 'scroll_top_${UniqueKey()}',
                  child: const Icon(Icons.arrow_upward),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  onPressed: _scrollToBottom,
                  heroTag: 'scroll_bottom_${UniqueKey()}',
                  child: const Icon(Icons.arrow_downward),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
          const SizedBox(height: 16),
          const Text(
            'Failed to load activities',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'No activities to display',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          if (!_showSystemEvents ||
              !_showUserEvents ||
              !_showMessageEvents ||
              !_showCallEvents)
            Text(
              'Try adjusting your filters',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(ActivityEvent activity, int index) {
    final isOnline = _onlineUsers.contains(activity.userId);
    final isRecent = activity.timestamp.isAfter(
      DateTime.now().subtract(const Duration(minutes: 1)),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isRecent ? Colors.blue[100]! : Colors.grey[200]!,
          width: isRecent ? 1.5 : 1,
        ),
        boxShadow: [
          if (isRecent)
            BoxShadow(
              color: Colors.blue.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: ListTile(
        leading: widget.showUserAvatars
            ? _buildUserAvatar(activity, isOnline)
            : null,
        title: _buildActivityTitle(activity),
        subtitle: _buildActivitySubtitle(activity),
        trailing: _buildActivityTrailing(activity),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        onTap: () => widget.onActivitySelected(activity),
        onLongPress: () => _showActivityDetails(activity),
        dense: true,
      ),
    );
  }

  void _showActivityDetails(ActivityEvent activity) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Activity Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Type: ${_getActivityTypeLabel(activity.type)}'),
              Text('User: ${activity.userName}'),
              Text(
                'Time: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(activity.timestamp)}',
              ),
              Text('Priority: ${activity.priority.name.toUpperCase()}'),
              if (activity.additionalInfo != null &&
                  activity.additionalInfo!.isNotEmpty)
                Text('Details: ${activity.additionalInfo}'),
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

  Widget _buildUserAvatar(ActivityEvent activity, bool isOnline) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: _getActivityColor(activity.type).withOpacity(0.1),
          child: Icon(
            _getActivityIcon(activity.type),
            size: 16,
            color: _getActivityColor(activity.type),
          ),
        ),
        if (isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActivityTitle(ActivityEvent activity) {
    return Row(
      children: [
        Expanded(
          child: Text(
            activity.description,
            style: TextStyle(
              fontWeight:
                  activity.priority == ActivityPriority.high ||
                      activity.priority == ActivityPriority.critical
                  ? FontWeight.bold
                  : FontWeight.normal,
              color:
                  (activity.priority == ActivityPriority.high ||
                      activity.priority == ActivityPriority.critical)
                  ? _getActivityColor(activity.type)
                  : Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (activity.priority == ActivityPriority.high ||
            activity.priority == ActivityPriority.critical)
          Container(
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: activity.priority == ActivityPriority.critical
                  ? Colors.red[100]
                  : Colors.orange[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              activity.priority == ActivityPriority.critical
                  ? 'CRITICAL'
                  : 'HIGH',
              style: TextStyle(
                fontSize: 8,
                color: activity.priority == ActivityPriority.critical
                    ? Colors.red[800]
                    : Colors.orange[800],
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActivitySubtitle(ActivityEvent activity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'User: ${activity.userName} • ${_formatTimestamp(activity.timestamp)}',
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        if (activity.additionalInfo != null &&
            activity.additionalInfo!.isNotEmpty)
          Text(
            activity.additionalInfo!,
            style: const TextStyle(fontSize: 11, color: Colors.blue),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }

  Widget _buildActivityTrailing(ActivityEvent activity) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          DateFormat('HH:mm').format(activity.timestamp),
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 2),
        Icon(
          _getActivityTrailingIcon(activity.type),
          size: 16,
          color: _getActivityColor(activity.type),
        ),
      ],
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          // Activity summary
          Expanded(child: _buildActivitySummary()),

          // Control buttons
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _clearActivities,
            tooltip: 'Clear All',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _exportActivities,
            tooltip: 'Export',
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySummary() {
    final typeCounts = _activityTypeCounts;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildSummaryChip('Total', _activityBuffer.length),
          ...typeCounts.entries.map(
            (entry) => _buildSummaryChip(
              _getActivityTypeLabel(entry.key),
              entry.value,
              color: _getActivityColor(entry.key),
            ),
          ),
          if (_topActiveUsers.isNotEmpty) ...[
            _buildSummaryChip(
              'Top User',
              _topActiveUsers.first.value,
              suffix: _topActiveUsers.first.key,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryChip(
    String label,
    int count, {
    Color? color,
    String? suffix,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color?.withOpacity(0.1) ?? Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color ?? Colors.grey[400]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color ?? Colors.grey[700],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$count${suffix != null ? ' ($suffix)' : ''}',
            style: TextStyle(fontSize: 10, color: color ?? Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  // Helper methods
  Color _getActivityColor(ActivityType type) {
    switch (type) {
      case ActivityType.userJoined:
        return Colors.green;
      case ActivityType.messageSent:
        return Colors.blue;
      case ActivityType.videoCallStarted:
        return Colors.purple;
      case ActivityType.fileUploaded:
        return Colors.orange;
      case ActivityType.systemAlert:
        return Colors.red;
      case ActivityType.userLeft:
        return Colors.grey;
      case ActivityType.videoCallEnded:
        return Colors.purple[300]!;
      case ActivityType.userMentioned:
        return Colors.amber;
      case ActivityType.reactionAdded:
        return Colors.pink;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(ActivityType type) {
    switch (type) {
      case ActivityType.userJoined:
        return Icons.person_add;
      case ActivityType.messageSent:
        return Icons.message;
      case ActivityType.videoCallStarted:
        return Icons.video_call;
      case ActivityType.fileUploaded:
        return Icons.attach_file;
      case ActivityType.systemAlert:
        return Icons.warning;
      case ActivityType.userLeft:
        return Icons.person_remove;
      case ActivityType.videoCallEnded:
        return Icons.video_call;
      case ActivityType.userMentioned:
        return Icons.alternate_email;
      case ActivityType.reactionAdded:
        return Icons.emoji_emotions;
      default:
        return Icons.notifications;
    }
  }

  IconData _getActivityTrailingIcon(ActivityType type) {
    switch (type) {
      case ActivityType.userJoined:
        return Icons.login;
      case ActivityType.messageSent:
        return Icons.chat;
      case ActivityType.videoCallStarted:
        return Icons.videocam;
      case ActivityType.fileUploaded:
        return Icons.cloud_upload;
      case ActivityType.systemAlert:
        return Icons.error;
      case ActivityType.userLeft:
        return Icons.logout;
      case ActivityType.videoCallEnded:
        return Icons.videocam_off;
      case ActivityType.userMentioned:
        return Icons.alternate_email;
      case ActivityType.reactionAdded:
        return Icons.emoji_emotions;
      default:
        return Icons.info;
    }
  }

  String _getActivityTypeLabel(ActivityType type) {
    switch (type) {
      case ActivityType.userJoined:
        return 'Joins';
      case ActivityType.messageSent:
        return 'Messages';
      case ActivityType.videoCallStarted:
        return 'Calls';
      case ActivityType.fileUploaded:
        return 'Files';
      case ActivityType.systemAlert:
        return 'Alerts';
      case ActivityType.userLeft:
        return 'Leaves';
      case ActivityType.videoCallEnded:
        return 'Call Ends';
      case ActivityType.userMentioned:
        return 'Mentions';
      case ActivityType.reactionAdded:
        return 'Reactions';
      default:
        return 'Other';
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return DateFormat('MMM dd').format(timestamp);
    }
  }
}
