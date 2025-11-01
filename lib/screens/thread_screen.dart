import 'dart:async';
import 'package:flutter/material.dart';
import 'package:enterprise_communication_pro/models/message_model.dart';
import 'package:enterprise_communication_pro/models/user_model.dart';
import 'package:enterprise_communication_pro/services/chat_service.dart';

import 'package:enterprise_communication_pro/widgets/file_attachment.dart';

class ThreadScreen extends StatefulWidget {
  final Message parentMessage;
  final UserModel currentUser;
  final String chatRoomId;

  const ThreadScreen({
    super.key,
    required this.parentMessage,
    required this.currentUser,
    required this.chatRoomId,
  });

  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _replyController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Message> _replies = [];
  bool _isLoading = true;
  bool _isSending = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _loadReplies();
  }

  void _loadReplies() {
    setState(() => _isLoading = true);
    // In a real app, you would fetch replies from your service
    // For now, we'll simulate loading
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    });
  }

  Future<void> _sendReply() async {
    if (_replyController.text.trim().isEmpty || _isSending) return;

    setState(() => _isSending = true);
    final replyContent = _replyController.text.trim();

    try {
      // Send reply message
      await _chatService.sendTextMessage(
        chatRoomId: widget.chatRoomId,
        senderId: widget.currentUser.id,
        senderName: widget.currentUser.name,
        content: replyContent,
        replyTo: widget.parentMessage.id, // Link to parent message
      );

      _replyController.clear();
      _scrollToBottom();

      // Show success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reply sent'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send reply: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _handleReaction(Message message, String emoji) async {
    try {
      await _chatService.toggleReaction(
        chatRoomId: widget.chatRoomId,
        messageId: message.id,
        emoji: emoji,
        userId: widget.currentUser.id,
        userName: widget.currentUser.name,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add reaction: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildParentMessage() {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with sender info
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: widget.parentMessage.senderImage != null
                      ? NetworkImage(widget.parentMessage.senderImage!)
                      : null,
                  child: widget.parentMessage.senderImage == null
                      ? Text(widget.parentMessage.senderName.substring(0, 1))
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.parentMessage.senderName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _formatTime(widget.parentMessage.timestamp),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Message content
            if (widget.parentMessage.hasFile)
              FileAttachment(message: widget.parentMessage)
            else
              Text(
                widget.parentMessage.content,
                style: const TextStyle(fontSize: 16),
              ),

            // Reactions
            if (widget.parentMessage.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: widget.parentMessage.reactions.map((reaction) {
                    return GestureDetector(
                      onTap: () =>
                          _handleReaction(widget.parentMessage, reaction.emoji),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Text(
                          '${reaction.emoji} ${widget.parentMessage.getReactionCount(reaction.emoji)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyBubble(Message reply) {
    final isMe = reply.senderId == widget.currentUser.id;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              radius: 16,
              backgroundImage: reply.senderImage != null
                  ? NetworkImage(reply.senderImage!)
                  : null,
              child: reply.senderImage == null
                  ? Text(reply.senderName.substring(0, 1))
                  : null,
            ),

          Flexible(
            child: Container(
              margin: EdgeInsets.only(
                left: isMe ? 50 : 8,
                right: isMe ? 8 : 50,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? Colors.blue : Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Text(
                      reply.senderName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isMe ? Colors.white70 : Colors.grey[700],
                      ),
                    ),

                  if (!isMe) const SizedBox(height: 4),

                  // Reply content
                  if (reply.hasFile)
                    FileAttachment(message: reply)
                  else
                    Text(
                      reply.content,
                      style: TextStyle(
                        color: isMe ? Colors.white : Colors.black,
                        fontSize: 14,
                      ),
                    ),

                  // Reactions
                  if (reply.reactions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 4,
                        children: reply.reactions.map((reaction) {
                          return GestureDetector(
                            onTap: () => _handleReaction(reply, reaction.emoji),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? Colors.blue[300]
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${reaction.emoji} ${reply.getReactionCount(reaction.emoji)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe ? Colors.white : Colors.grey[700],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (isMe)
            CircleAvatar(
              radius: 16,
              backgroundImage: widget.currentUser.imageUrl != null
                  ? NetworkImage(widget.currentUser.imageUrl!)
                  : null,
              child: widget.currentUser.imageUrl == null
                  ? Text(widget.currentUser.name.substring(0, 1))
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _buildRepliesList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_replies.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No replies yet',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Be the first to reply to this message',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      itemCount: _replies.length,
      itemBuilder: (context, index) => _buildReplyBubble(_replies[index]),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _replyController,
              decoration: InputDecoration(
                hintText: 'Reply to ${widget.parentMessage.senderName}...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              maxLines: null,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _isSending ? null : _sendReply,
            icon: _isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send, color: Colors.blue),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${timestamp.month}/${timestamp.day}/${timestamp.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thread'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              // TODO: Implement thread options
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Parent message
          _buildParentMessage(),

          const Divider(height: 1),

          // Replies count header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.grey[50],
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline,
                  size: 16,
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  '${widget.parentMessage.totalReplies} ${widget.parentMessage.totalReplies == 1 ? 'reply' : 'replies'}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Replies list
          Expanded(child: _buildRepliesList()),

          // Input area
          _buildInputArea(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _replyController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }
}
