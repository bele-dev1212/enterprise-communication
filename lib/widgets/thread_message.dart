import 'package:flutter/material.dart';
import 'package:enterprise_communication_pro/models/message_model.dart';
import 'package:enterprise_communication_pro/widgets/file_attachment.dart';

class ThreadMessage extends StatelessWidget {
  final Message message;
  final bool showThreadInfo;
  final VoidCallback? onTap;
  final bool isCompact;

  const ThreadMessage({
    super.key,
    required this.message,
    this.showThreadInfo = true,
    this.onTap,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thread header with sender info
            if (showThreadInfo && !isCompact) _buildThreadHeader(),

            // Original message content
            _buildMessageContent(),

            // Thread info footer
            if (message.hasReplies && showThreadInfo) _buildThreadFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildThreadHeader() {
    return Row(
      children: [
        // Sender avatar
        CircleAvatar(
          radius: 12,
          backgroundImage: message.senderImage != null
              ? NetworkImage(message.senderImage!)
              : null,
          child: message.senderImage == null
              ? Text(
                  message.senderName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontSize: 10),
                )
              : null,
        ),
        const SizedBox(width: 8),

        // Sender name and time
        Expanded(
          child: Text(
            message.senderName,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
        ),

        // Timestamp
        Text(
          _formatTime(message.timestamp),
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildMessageContent() {
    return Padding(
      padding: EdgeInsets.only(
        top: (showThreadInfo && !isCompact) ? 8 : 0,
        bottom: message.hasReplies && showThreadInfo ? 8 : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Message text or file
          if (message.hasFile)
            FileAttachment(message: message)
          else
            Text(
              message.content,
              style: TextStyle(
                fontSize: isCompact ? 14 : 16,
                color: Colors.grey[800],
              ),
              maxLines: isCompact ? 2 : null,
              overflow: isCompact ? TextOverflow.ellipsis : null,
            ),

          // Reactions
          if (message.reactions.isNotEmpty && !isCompact)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                children: message.reactions.map((reaction) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Text(
                      '${reaction.emoji} ${message.getReactionCount(reaction.emoji)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildThreadFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          Icon(Icons.chat_bubble_outline, size: 14, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(
            '${message.totalReplies} ${message.totalReplies == 1 ? 'reply' : 'replies'}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            'View thread',
            style: TextStyle(
              fontSize: 12,
              color: Colors.blue[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(
      timestamp.year,
      timestamp.month,
      timestamp.day,
    );

    if (messageDate == today) {
      return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else {
      return '${timestamp.month}/${timestamp.day}';
    }
  }
}

// Compact thread message for use in message bubbles
class CompactThreadMessage extends StatelessWidget {
  final Message parentMessage;
  final VoidCallback onTap;

  const CompactThreadMessage({
    super.key,
    required this.parentMessage,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.8),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            // Thread icon
            Icon(Icons.chat_bubble_outline, size: 16, color: Colors.blue[600]),
            const SizedBox(width: 8),

            // Message preview
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parentMessage.senderName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    parentMessage.content.length > 50
                        ? '${parentMessage.content.substring(0, 50)}...'
                        : parentMessage.content,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Reply count
            if (parentMessage.hasReplies)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  parentMessage.totalReplies.toString(),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.blue[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
