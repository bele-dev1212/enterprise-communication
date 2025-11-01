import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import 'security_indicator.dart';

class EncryptedMessageBubble extends StatelessWidget {
  final Message message;
  final UserModel currentUser;
  final bool isOwnMessage;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onReply;
  final VoidCallback? onRecall;
  final VoidCallback? onReact;
  final bool showSecurityIndicator;

  const EncryptedMessageBubble({
    super.key,
    required this.message,
    required this.currentUser,
    required this.isOwnMessage,
    this.onTap,
    this.onLongPress,
    this.onReply,
    this.onRecall,
    this.onReact,
    this.showSecurityIndicator = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isOwnMessage
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isOwnMessage) _buildAvatar(),
          Expanded(
            child: Column(
              crossAxisAlignment: isOwnMessage
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isOwnMessage) _buildSenderInfo(),
                const SizedBox(height: 2),
                _buildMessageBubble(context),

                // 🔄 NEW: MESSAGE STATUS INDICATORS
                if (isOwnMessage) ..._buildDeliveryStatusIndicators(context),

                if (showSecurityIndicator) ...[
                  const SizedBox(height: 4),
                  _buildSecurityInfo(),
                ],
              ],
            ),
          ),
          if (isOwnMessage) _buildAvatar(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: CircleAvatar(
        radius: 16,
        backgroundImage: message.senderImage != null
            ? NetworkImage(message.senderImage!)
            : null,
        child: message.senderImage == null
            ? Text(
                message.senderName[0].toUpperCase(),
                style: const TextStyle(fontSize: 12),
              )
            : null,
      ),
    );
  }

  Widget _buildSenderInfo() {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 2),
      child: Text(
        message.senderName,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _getBubbleColor(),
          borderRadius: _getBubbleBorderRadius(),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reply context if this is a reply
            if (message.isReply && message.parentMessage != null) ...[
              _buildReplyContext(),
              const SizedBox(height: 8),
            ],

            // Message content
            _buildMessageContent(),

            // File attachment if present
            if (message.hasFile) ...[
              const SizedBox(height: 8),
              _buildFileAttachment(),
            ],

            // Message metadata
            const SizedBox(height: 4),
            _buildMessageMetadata(),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyContext() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Container(width: 3, height: 24, color: Colors.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.parentMessage!.senderName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message.parentMessage!.content.length > 50
                      ? '${message.parentMessage!.content.substring(0, 50)}...'
                      : message.parentMessage!.content,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageContent() {
    if (message.shouldHideContent) {
      return _buildHiddenContent();
    }

    if (message.isEncrypted && message.encryptedContent != null) {
      return _buildEncryptedContent();
    }

    // Build regular content with mentions
    return _buildTextWithMentions(message.displayContent);
  }

  Widget _buildHiddenContent() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_getHiddenContentIcon(), size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          message.displayContent,
          style: const TextStyle(
            fontStyle: FontStyle.italic,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  IconData _getHiddenContentIcon() {
    if (message.isRecalled) return Icons.undo;
    if (message.hasExpired) return Icons.timer_off;
    if (message.isSelfDestructingNow) return Icons.delete_forever;
    return Icons.lock;
  }

  Widget _buildEncryptedContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.security, size: 16, color: Colors.green),
            const SizedBox(width: 8),
            const Text(
              'Encrypted Message',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Row(
            children: [
              const Icon(Icons.vpn_key, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tap to decrypt with your private key',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextWithMentions(String text) {
    final mentionRegex = RegExp(r'@(\w+)');
    final parts = text.split(mentionRegex);
    final matches = mentionRegex.allMatches(text);

    if (matches.isEmpty) {
      return Text(text, style: const TextStyle(fontSize: 16));
    }

    final spans = <TextSpan>[];
    for (int i = 0; i < parts.length; i++) {
      spans.add(TextSpan(text: parts[i]));
      if (i < matches.length) {
        final mention = matches.elementAt(i).group(1)!;
        spans.add(
          TextSpan(
            text: '@$mention',
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 16, color: Colors.black),
        children: spans,
      ),
    );
  }

  Widget _buildFileAttachment() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Text(message.fileIcon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.fileName ?? 'Unknown file',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${message.displayFileType} • ${message.displayFileSize}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (message.fileStatus == FileStatus.downloading)
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                value: message.uploadProgress,
                strokeWidth: 2,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageMetadata() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatTime(message.timestamp),
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        if (message.isEdited) ...[
          const SizedBox(width: 4),
          const Text(
            'edited',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],

        // 🔄 UPDATED: Enhanced delivery status indicators
        if (isOwnMessage) ...[
          const SizedBox(width: 4),
          _buildEnhancedDeliveryStatus(),
        ],
      ],
    );
  }

  // 🔄 NEW: Enhanced delivery status widget
  Widget _buildEnhancedDeliveryStatus() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Status icon with color coding
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(_getStatusIcon(), size: 12, color: _getStatusColor()),
        ),
        const SizedBox(width: 4),

        // Status text
        Text(
          _getStatusText(),
          style: TextStyle(
            fontSize: 11,
            color: _getStatusColor(),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // 🔄 NEW: Get status color based on delivery status
  Color _getStatusColor() {
    switch (message.deliveryStatus) {
      case MessageDeliveryStatus.sending:
        return Colors.orange;
      case MessageDeliveryStatus.sent:
        return Colors.grey;
      case MessageDeliveryStatus.delivered:
        return Colors.green;
      case MessageDeliveryStatus.read:
        return Colors.blue;
      case MessageDeliveryStatus.failed:
        return Colors.red;
    }
  }

  // 🔄 NEW: Get status icon based on delivery status
  IconData _getStatusIcon() {
    switch (message.deliveryStatus) {
      case MessageDeliveryStatus.sending:
        return Icons.access_time;
      case MessageDeliveryStatus.sent:
        return Icons.done;
      case MessageDeliveryStatus.delivered:
        return Icons.done_all;
      case MessageDeliveryStatus.read:
        return Icons.remove_red_eye;
      case MessageDeliveryStatus.failed:
        return Icons.error_outline;
    }
  }

  // 🔄 NEW: Get status text based on delivery status
  String _getStatusText() {
    switch (message.deliveryStatus) {
      case MessageDeliveryStatus.sending:
        return 'Sending';
      case MessageDeliveryStatus.sent:
        return 'Sent';
      case MessageDeliveryStatus.delivered:
        return 'Delivered';
      case MessageDeliveryStatus.read:
        return 'Read';
      case MessageDeliveryStatus.failed:
        return 'Failed';
    }
  }

  // 🔄 NEW: Build delivery status indicators below message
  List<Widget> _buildDeliveryStatusIndicators(BuildContext context) {
    if (!isOwnMessage) return [];

    return [
      const SizedBox(height: 2),

      // Main delivery status
      Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Delivery status with icon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _getStatusColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_getStatusIcon(), size: 12, color: _getStatusColor()),
                  const SizedBox(width: 4),
                  Text(
                    _getStatusText(),
                    style: TextStyle(
                      fontSize: 10,
                      color: _getStatusColor(),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Read receipts if available
            if (message.readReceipts.isNotEmpty) ..._buildReadReceipts(),
          ],
        ),
      ),

      // Failed message retry option
      if (message.deliveryStatus == MessageDeliveryStatus.failed) ...[
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: () {
              // TODO: Implement retry logic
              _showRetryOptions(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.refresh, size: 12, color: Colors.red),
                  const SizedBox(width: 4),
                  Text(
                    'Tap to retry',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ];
  }

  // 🔄 NEW: Build read receipts display
  List<Widget> _buildReadReceipts() {
    if (message.readReceipts.isEmpty) return [];

    final receipts = message.readReceipts.entries.toList();

    // Show max 3 avatars for read receipts
    final displayReceipts = receipts.take(3).toList();
    final remainingCount = receipts.length - 3;

    return [
      const SizedBox(width: 8),
      Stack(
        children: [
          // Read receipt avatars
          for (int i = 0; i < displayReceipts.length; i++)
            Positioned(
              left: i * 12.0,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: Icon(Icons.done_all, size: 10, color: Colors.white),
              ),
            ),

          // Remaining count badge
          if (remainingCount > 0)
            Positioned(
              left: displayReceipts.length * 12.0,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: Center(
                  child: Text(
                    '+$remainingCount',
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),

      // Read time tooltip
      const SizedBox(width: 4),
      Tooltip(
        message:
            'Read by ${receipts.length} user${receipts.length > 1 ? 's' : ''}',
        child: Icon(Icons.info_outline, size: 12, color: Colors.grey[400]),
      ),
    ];
  }

  Widget _buildSecurityInfo() {
    return Builder(
      builder: (builderContext) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: isOwnMessage
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              SecurityIndicator(
                message: message,
                size: SecurityIndicatorSize.small,
                showText: true,
                onTap: () {
                  _showSecurityDetails(builderContext);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getBubbleColor() {
    if (message.isRecalled || message.hasExpired) {
      return Colors.grey[100]!;
    }

    // 🔄 NEW: Different colors for failed messages
    if (message.deliveryStatus == MessageDeliveryStatus.failed) {
      return Colors.red[50]!;
    }

    return isOwnMessage ? Colors.blue[50]! : Colors.white;
  }

  BorderRadius _getBubbleBorderRadius() {
    const radius = Radius.circular(16);
    if (isOwnMessage) {
      return const BorderRadius.only(
        topLeft: radius,
        topRight: radius,
        bottomLeft: radius,
        bottomRight: Radius.circular(4),
      );
    } else {
      return const BorderRadius.only(
        topLeft: radius,
        topRight: radius,
        bottomLeft: Radius.circular(4),
        bottomRight: radius,
      );
    }
  }

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  void _showRetryOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Message Failed to Send',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message.failureReason ?? 'Unknown error occurred',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      // TODO: Implement retry send
                    },
                    child: const Text('Try Again'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      // TODO: Implement edit and resend
                    },
                    child: const Text('Edit & Resend'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // TODO: Implement delete failed message
              },
              child: const Text(
                'Delete Message',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSecurityDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Message Security Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSecurityDetailItem('Status', message.securityStatus),

            // 🔄 NEW: Delivery status in security details
            _buildSecurityDetailItem(
              'Delivery Status',
              message.deliveryStatusText,
            ),

            // 🔄 NEW: Read receipts in security details
            if (message.readReceipts.isNotEmpty) ...[
              _buildSecurityDetailItem(
                'Read By',
                '${message.readReceipts.length} user${message.readReceipts.length > 1 ? 's' : ''}',
              ),
              for (final entry in message.readReceipts.entries.take(3))
                _buildSecurityDetailItem(
                  '  - User ${entry.key}',
                  _formatTime(entry.value),
                ),
              if (message.readReceipts.length > 3)
                _buildSecurityDetailItem(
                  '  ...',
                  'and ${message.readReceipts.length - 3} more',
                ),
            ],

            _buildSecurityDetailItem(
              'Encrypted',
              message.isEncrypted ? 'Yes' : 'No',
            ),
            if (message.isEncrypted) ...[
              _buildSecurityDetailItem(
                'Algorithm',
                message.encryptionAlgorithm ?? 'Unknown',
              ),
            ],
            if (message.expiresAt != null) ...[
              _buildSecurityDetailItem(
                'Expires',
                _formatTime(message.expiresAt!),
              ),
            ],
            if (message.isSelfDestructing) ...[
              _buildSecurityDetailItem('Self-Destruct', 'Enabled'),
              _buildSecurityDetailItem(
                'Duration',
                message.selfDestructDuration != null
                    ? _formatDuration(message.selfDestructDuration!)
                    : 'Unknown',
              ),
            ],
            if (message.screenshotDetected) ...[
              _buildSecurityDetailItem('Screenshot Detected', 'Yes'),
              _buildSecurityDetailItem(
                'Detected At',
                message.screenshotDetectedAt != null
                    ? _formatTime(message.screenshotDetectedAt!)
                    : 'Unknown',
              ),
            ],
            if (message.isRecalled) ...[
              _buildSecurityDetailItem(
                'Recalled By',
                message.recalledBy ?? 'Unknown',
              ),
              _buildSecurityDetailItem(
                'Recalled At',
                message.recalledAt != null
                    ? _formatTime(message.recalledAt!)
                    : 'Unknown',
              ),
            ],
          ],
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

  Widget _buildSecurityDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(value),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays} day${duration.inDays > 1 ? 's' : ''}';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} hour${duration.inHours > 1 ? 's' : ''}';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes} minute${duration.inMinutes > 1 ? 's' : ''}';
    } else {
      return '${duration.inSeconds} second${duration.inSeconds > 1 ? 's' : ''}';
    }
  }
}
