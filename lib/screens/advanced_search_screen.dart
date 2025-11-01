import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';

class AdvancedSearchScreen extends StatefulWidget {
  final String userId;

  const AdvancedSearchScreen({super.key, required this.userId});

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  MessageType? _selectedType;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Search'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search messages...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: _chatService.advancedSearch(
                userId: widget.userId,
                query: _searchQuery.isEmpty ? null : _searchQuery,
                messageType: _selectedType,
                startDate: _startDate,
                endDate: _endDate,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No messages found'));
                }

                final messages = snapshot.data!;
                return ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return ListTile(
                      leading: Icon(_getMessageIcon(message.type)),
                      title: Text(message.content),
                      subtitle: Text(
                        '${_formatDate(message.timestamp)} • ${message.senderName}',
                      ),
                      trailing: Text(_getMessageTypeText(message.type)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Filters'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<MessageType>(
              value: _selectedType,
              hint: const Text('Message Type'),
              items: MessageType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(_getMessageTypeText(type)),
                );
              }).toList(),
              onChanged: (type) => setState(() => _selectedType = type),
            ),
            // Add date pickers for startDate and endDate
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  IconData _getMessageIcon(MessageType type) {
    switch (type) {
      case MessageType.image:
        return Icons.image;
      case MessageType.video:
        return Icons.video_library;
      case MessageType.file:
        return Icons.attach_file;
      case MessageType.audio:
        return Icons.audiotrack;
      default:
        return Icons.chat;
    }
  }

  String _getMessageTypeText(MessageType type) {
    return type.toString().split('.').last;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
