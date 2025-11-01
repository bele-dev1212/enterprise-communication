import 'dart:async';
import 'dart:io';
import 'package:enterprise_communication_pro/models/chat_room_model.dart';
import 'package:enterprise_communication_pro/models/message_model.dart';
import 'package:enterprise_communication_pro/models/user_model.dart';
import 'package:enterprise_communication_pro/services/chat_service.dart';
import 'package:enterprise_communication_pro/services/file_service.dart';
import 'package:enterprise_communication_pro/widgets/reaction_picker.dart';
import 'package:enterprise_communication_pro/widgets/file_attachment.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
// ADD THIS IMPORT

class ChatScreen extends StatefulWidget {
  final UserModel currentUser;
  final UserModel? otherUser;
  final ChatRoom? chatRoom;
  final String? highlightMessageId;
  final String? chatRoomId;
  final String currentUserId;
  final SharedPreferences prefs;
  final VoidCallback onLogout;
  const ChatScreen({
    super.key,
    required this.currentUser,
    this.chatRoomId,
    required this.currentUserId,
    this.otherUser,
    this.chatRoom,
    this.highlightMessageId,
    required this.prefs,
    required this.onLogout,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final FileService _fileService = FileService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isSending = false;
  bool _isLoading = true;
  Timer? _typingTimer;
  Map<String, double> _uploadProgress = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      print('🔍 ChatScreen mounted - checking navigation stack');
      print('   Current route: ${ModalRoute.of(context)?.settings.name}');
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAsync();
    });
  }

  Future<void> _initializeAsync() async {
    setState(() => _isLoading = true);
    await _markAllMessagesAsRead();
    await _loadMessages();
    await _setupTypingListener();
    await testFix();
    setState(() => _isLoading = false);
  }

  Future<void> _markAllMessagesAsRead() async {
    final chatRoomId = _getDirectChatRoomId();
    if (chatRoomId == null) return;

    try {
      await _chatService.markAllMessagesAsRead(
        chatRoomId: chatRoomId,
        userId: widget.currentUserId,
      );
      print('✅ All messages marked as read');
    } catch (e) {
      print('❌ Error marking messages as read: $e');
    }
  }

  Future<void> _loadMessages() async {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId != null) {
      await _chatService.markAllMessagesAsRead(
        chatRoomId: chatRoomId,
        userId: widget.currentUser.id,
      );
    }
  }

  Future<void> _setupTypingListener() async {
    final chatRoomId = _getDirectChatRoomId();
    if (chatRoomId != null) {
      _chatService.getTypingUsers(chatRoomId).listen((typingUsers) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  String? _getDirectChatRoomId() {
    if (widget.chatRoomId != null && widget.chatRoomId!.isNotEmpty) {
      return widget.chatRoomId;
    }
    if (widget.otherUser != null) {
      final users = [widget.currentUser.id, widget.otherUser!.id]..sort();
      return 'direct_${users.join('_')}';
    }
    if (widget.chatRoom != null) {
      return widget.chatRoom!.id;
    }
    return null;
  }

  Future<void> _pickAndSendImage() async {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        await _sendFileMessage(
          file: File(image.path),
          fileName: image.name,
          type: MessageType.image,
          chatRoomId: chatRoomId,
        );
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick image: $e');
    }
  }

  Future<void> _pickAndSendImageFromCamera() async {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        await _sendFileMessage(
          file: File(image.path),
          fileName: image.name,
          type: MessageType.image,
          chatRoomId: chatRoomId,
        );
      }
    } catch (e) {
      _showErrorSnackBar('Failed to capture image: $e');
    }
  }

  Future<void> _sendFileMessage({
    required File file,
    required String fileName,
    required MessageType type,
    required String chatRoomId,
  }) async {
    if (!_fileService.validateFileSize(file)) {
      _showErrorSnackBar('File size too large. Maximum 50MB allowed.');
      return;
    }

    if (!_fileService.isFileExtensionAllowed(fileName)) {
      _showErrorSnackBar('File type not allowed.');
      return;
    }

    final tempMessageId = 'temp_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _uploadProgress[tempMessageId] = 0.0;
    });

    try {
      await _ensureChatRoomExists();

      final fileUrl = await _fileService.uploadFile(
        file: file,
        chatRoomId: chatRoomId,
        userId: widget.currentUser.id,
      );

      setState(() {
        _uploadProgress[tempMessageId] = 1.0;
      });

      await _chatService.sendMessage(
        chatRoomId: chatRoomId,
        senderId: widget.currentUser.id,
        type: type,
        content: fileName,
        fileUrl: fileUrl,
        mentions: [],
        recipientId: '',
      );

      _scrollToBottom();
    } catch (e) {
      _showErrorSnackBar('Failed to send file: $e');
      setState(() {
        _uploadProgress.remove(tempMessageId);
      });
    } finally {
      if (mounted) {
        setState(() {
          _uploadProgress.remove(tempMessageId);
        });
      }
    }
  }

  Future<void> _ensureChatRoomExists() async {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    try {
      if (widget.otherUser != null) {
        await _chatService.ensureChatRoomExists(
          widget.currentUser.id,
          widget.otherUser!.id,
        );
      }
    } catch (e) {
      print('Error ensuring chat room exists: $e');
    }
  }

  Future<void> _downloadFile(Message message) async {
    if (message.fileUrl == null || message.fileName == null) return;

    try {
      setState(() {
        _uploadProgress[message.id] = 0.0;
      });

      await _fileService.downloadFile(message.fileUrl!, message.fileName!);

      setState(() {
        _uploadProgress[message.id] = 1.0;
      });

      _showSuccessSnackBar('File downloaded successfully');

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _uploadProgress.remove(message.id);
          });
        }
      });
    } catch (e) {
      _showErrorSnackBar('Failed to download file: $e');
      setState(() {
        _uploadProgress.remove(message.id);
      });
    }
  }

  void _viewFile(Message message) {
    if (message.fileUrl == null) return;

    if (message.isImageFile) {
      _showImagePreview(message);
    } else {
      _showFileOptions(message);
    }
  }

  void _showImagePreview(Message message) {
    if (message.fileUrl == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(
              message.fileName ?? 'Image',
              style: const TextStyle(color: Colors.white),
            ),
            actions: [
              IconButton(
                onPressed: () => _downloadFile(message),
                icon: const Icon(Icons.download, color: Colors.white),
              ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              minScale: 0.5,
              maxScale: 3.0,
              child: Image.network(
                message.fileUrl!,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 64, color: Colors.white),
                      const SizedBox(height: 16),
                      const Text(
                        'Failed to load image',
                        style: TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _downloadFile(message),
                        child: const Text('Download Instead'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showFileOptions(Message message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File Options'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${message.fileName}'),
            Text('Type: ${message.displayFileType}'),
            Text('Size: ${message.displayFileSize}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _downloadFile(message);
            },
            child: const Text('Download'),
          ),
        ],
      ),
    );
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _isSending) return;

    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    setState(() => _isSending = true);
    final messageContent = _messageController.text.trim();

    try {
      final messageId = Uuid().v4();
      print('📤 Sending message with ID: $messageId');

      await _ensureChatRoomExists();

      await _chatService.sendMessage(
        chatRoomId: chatRoomId,
        senderId: widget.currentUser.id,
        type: MessageType.text,
        content: messageContent,
        mentions: [],
        recipientId: '',
      );

      print('🔍 Checking message delivery...');
      await _chatService.debugMessageDelivery(chatRoomId, messageId);

      _messageController.clear();
      _stopTypingIndicator();
      _scrollToBottom();

      print('✅ Message sent and verified successfully!');
    } catch (e) {
      print('❌ Failed to send message: $e');
      _showErrorSnackBar('Failed to send message: $e');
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

  void _handleTyping() {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    _typingTimer?.cancel();

    _chatService.sendTypingIndicator(
      chatRoomId: chatRoomId,
      userId: widget.currentUser.id,
      userName: widget.currentUser.name,
      isTyping: true,
    );

    _typingTimer = Timer(const Duration(seconds: 1), _stopTypingIndicator);
  }

  void _stopTypingIndicator() {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId != null) {
      _chatService.sendTypingIndicator(
        chatRoomId: chatRoomId,
        userId: widget.currentUser.id,
        userName: widget.currentUser.name,
        isTyping: false,
      );
    }
  }

  void _handleReaction(Message message, String emoji) async {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    try {
      await _chatService.toggleReaction(
        chatRoomId: chatRoomId,
        messageId: message.id,
        emoji: emoji,
        userId: widget.currentUser.id,
        userName: widget.currentUser.name,
      );
    } catch (e) {
      _showErrorSnackBar('Failed to add reaction: $e');
    }
  }

  void _showReactionPicker(Message message) {
    final currentReaction = message.getUserReaction(widget.currentUser.id);
    final String? selectedReaction =
        (currentReaction != null && currentReaction.emoji.isNotEmpty)
        ? currentReaction.emoji
        : null;

    showReactionPicker(
      context: context,
      onReactionSelected: (emoji) => _handleReaction(message, emoji),
      selectedReaction: selectedReaction,
      showRemoveOption: selectedReaction != null,
    );
  }

  Widget _buildMessageBubble(Message message) {
    final isMe = message.senderId == widget.currentUser.id;
    final hasReadReceipt = isMe && message.readBy.isNotEmpty;
    final uploadProgress = _uploadProgress[message.id];

    final String displayName = isMe
        ? widget.currentUser.name
        : (widget.chatRoom?.isGroup == true
              ? message.senderName
              : widget.otherUser?.name ?? 'Other User');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMe) _buildAvatar(widget.otherUser),
          if (!isMe) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isMe) _buildSenderName(displayName),
                GestureDetector(
                  onLongPress: () => _showReactionPicker(message),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.blue : Colors.grey[200],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (uploadProgress != null && uploadProgress < 1.0)
                          _buildUploadProgress(
                            uploadProgress,
                            message.fileName ?? 'File',
                          ),
                        if (message.hasFile && uploadProgress == null)
                          FileAttachment(
                            message: message,
                            onDownload: () => _downloadFile(message),
                            onPreview: () => _viewFile(message),
                          )
                        else if (message.hasFile &&
                            uploadProgress != null &&
                            uploadProgress >= 1.0)
                          FileAttachment(
                            message: message,
                            onDownload: () => _downloadFile(message),
                            onPreview: () => _viewFile(message),
                          )
                        else
                          Text(
                            message.content,
                            style: TextStyle(
                              color: isMe ? Colors.white : Colors.black,
                              fontSize: 16,
                            ),
                          ),
                        if (message.reactions.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: ReactionBar(
                              reactions: message.reactions,
                              onReactionTap: (emoji) =>
                                  _handleReaction(message, emoji),
                              currentUserId: widget.currentUser.id,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 8, right: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(message.timestamp),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      if (hasReadReceipt) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.done_all,
                          size: 12,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          'Read by ${message.readBy.length}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isMe) const SizedBox(width: 8),
          if (isMe) _buildAvatar(widget.currentUser),
        ],
      ),
    );
  }

  Widget _buildUploadProgress(double progress, String fileName) {
    return Column(
      children: [
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade400),
        ),
        const SizedBox(height: 8),
        Text(
          'Uploading $fileName... ${(progress * 100).toStringAsFixed(0)}%',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildAvatar(UserModel? user) {
    if (user == null) {
      return const CircleAvatar(
        backgroundColor: Colors.grey,
        child: Icon(Icons.person, color: Colors.white),
      );
    }

    return CircleAvatar(
      backgroundImage: user.imageUrl != null
          ? NetworkImage(user.imageUrl!)
          : null,
      child: user.imageUrl == null
          ? Text(user.name.substring(0, 1).toUpperCase())
          : null,
    );
  }

  Widget _buildSenderName(String senderName) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 2),
      child: Text(
        senderName,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildMessageList() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading messages...'),
          ],
        ),
      );
    }

    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) {
      return const Center(child: Text('Unable to load chat'));
    }

    return StreamBuilder<List<Message>>(
      stream: _chatService.getMessages(chatRoomId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final messages = snapshot.data ?? [];

        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                reverse: true,
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];

                  if (!message.isReadByUser(widget.currentUser.id) &&
                      message.senderId != widget.currentUser.id) {
                    Future.delayed(const Duration(milliseconds: 100), () {
                      _chatService.markMessageAsRead(
                        chatRoomId: chatRoomId,
                        messageId: message.id,
                        userId: widget.currentUser.id,
                      );
                    });
                  }

                  return _buildMessageBubble(message);
                },
              ),
            ),
          ],
        );
      },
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
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'gallery':
                  _pickAndSendImage();
                  break;
                case 'camera':
                  _pickAndSendImageFromCamera();
                  break;
                case 'file':
                  _pickAndSendFile();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'gallery',
                child: Row(
                  children: [
                    Icon(Icons.photo_library),
                    SizedBox(width: 8),
                    Text('Photo Library'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'camera',
                child: Row(
                  children: [
                    Icon(Icons.camera_alt),
                    SizedBox(width: 8),
                    Text('Take Photo'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'file',
                child: Row(
                  children: [
                    Icon(Icons.attach_file),
                    SizedBox(width: 8),
                    Text('Other Files'),
                  ],
                ),
              ),
            ],
            child: const Icon(Icons.attach_file, color: Colors.grey),
          ),
          Expanded(
            child: TextField(
              controller: _messageController,
              onChanged: (text) => _handleTyping(),
              onSubmitted: (text) => _sendMessage(),
              decoration: InputDecoration(
                hintText: 'Type a message...',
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
            onPressed: _isSending ? null : _sendMessage,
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
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(
      timestamp.year,
      timestamp.month,
      timestamp.day,
    );

    if (messageDate == today) {
      return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else {
      return '${timestamp.month}/${timestamp.day} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    // DEBUG: Check what data we're receiving
    print('🎯 ChatScreen received:');
    print('   chatRoom: ${widget.chatRoom?.id}');
    print('   chatRoomId: ${widget.chatRoomId}');
    print('   otherUser: ${widget.otherUser?.name}');

    // If no valid data, show error
    if ((widget.chatRoomId == null || widget.chatRoomId!.isEmpty) &&
        widget.chatRoom == null &&
        widget.otherUser == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text('Error'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, size: 64, color: Colors.red),
              SizedBox(height: 20),
              Text('Invalid chat data'),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            print('🔄 ChatScreen: Going back...');

            // ✅ ALWAYS prefer popping — EnhancedHomeScreen should already be in the stack
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
              print('✅ Popped back to EnhancedHomeScreen');
            } else {
              // 🛑 This should rarely happen — only if navigation stack was broken
              // Instead of recreating EnhancedHomeScreen manually (which loses admin state),
              // go to the named root route '/' which should be properly initialized in main.dart
              print('⚠️ Cannot pop — returning to root route');
              Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
            }
          },
        ),
        title: Row(
          children: [
            _buildAvatar(widget.otherUser),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.otherUser?.name ??
                      widget.chatRoom?.name ??
                      'Unknown Chat',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                _buildUnreadCounter(),
              ],
            ),
          ],
        ),
        actions: [
          // ADD CALL BUTTONS HERE
          Row(
            children: [
              // Voice Call Button

              // Video Call Button
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.black),
                onPressed: _showChatOptions,
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessageList()),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildUnreadCounter() {
    return const SizedBox.shrink();
  }

  Future<void> _pickAndSendFile() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileName = result.files.single.name;

        await _uploadAndSendFile(file, fileName);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to pick file: $e')));
    }
  }

  Future<void> _uploadAndSendFile(File file, String fileName) async {
    try {
      await _ensureChatRoomExists();

      final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
      if (chatRoomId == null) return;

      final fileUrl = await _chatService.uploadFile(file, fileName);

      await _chatService.sendMessage(
        chatRoomId: chatRoomId,
        senderId: widget.currentUser.id,
        type: MessageType.file,
        content: fileName,
        fileUrl: fileUrl,
        mentions: [],
        recipientId: '',
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send file: $e')));
    }
  }

  Future<void> testFix() async {
    final chatRoomId = widget.chatRoom?.id ?? _getDirectChatRoomId();
    if (chatRoomId == null) return;

    print('Testing chat room: $chatRoomId');
    await _ensureChatRoomExists();
    print('✅ Chat room ensured - ready to send messages!');
  }

  void _showChatOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Send Image from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendImageFromCamera();
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: const Text('Send Other Files'),
              onTap: () {
                Navigator.pop(context);
                _pickAndSendFile();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.clear_all, color: Colors.red),
              title: const Text(
                'Clear Chat',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _showClearChatDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showClearChatDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text(
          'Are you sure you want to clear all messages? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showErrorSnackBar('Clear chat functionality not implemented');
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    _stopTypingIndicator();
    super.dispose();
  }
}
