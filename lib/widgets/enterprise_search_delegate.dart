import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import '../services/chat_service.dart';

class EnterpriseSearchDelegate extends SearchDelegate<String> {
  final ChatService chatService;
  final UserModel currentUser;
  final String? chatRoomId;
  final Function(ChatRoom)? onChatSelected;
  final Function(Message)? onMessageSelected;

  EnterpriseSearchDelegate({
    required this.chatService,
    required this.currentUser,
    this.chatRoomId,
    this.onChatSelected,
    this.onMessageSelected,
  });

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
          },
        ),
      IconButton(
        icon: const Icon(Icons.filter_list),
        onPressed: () {
          _showFilterOptions(context);
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, '');
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    if (query.isEmpty) {
      return _buildRecentSearches();
    }
    return _buildSearchResults();
  }

  Widget _buildRecentSearches() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Recent Searches',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              // Recent search items would go here
              // For now, showing quick action categories
              _buildQuickSearchCategory(
                icon: Icons.message,
                title: 'Search Messages',
                subtitle: 'Find text in conversations',
                onTap: () {
                  query = 'message:';
                },
              ),
              _buildQuickSearchCategory(
                icon: Icons.people,
                title: 'Search Contacts',
                subtitle: 'Find people or groups',
                onTap: () {
                  query = 'chat:';
                },
              ),
              _buildQuickSearchCategory(
                icon: Icons.image,
                title: 'Media & Files',
                subtitle: 'Photos, videos, documents',
                onTap: () {
                  query = 'file:';
                },
              ),
              _buildQuickSearchCategory(
                icon: Icons.link,
                title: 'Links',
                subtitle: 'Shared URLs and links',
                onTap: () {
                  query = 'link:';
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickSearchCategory({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildSearchResults() {
    if (query.isEmpty) {
      return const Center(
        child: Text('Enter a search term to find messages, chats, or files'),
      );
    }

    return StreamBuilder<List<Message>>(
      stream: chatRoomId != null
          ? chatService.searchMessagesInChatRoom(
              chatRoomId: chatRoomId!,
              query: query,
            )
          : chatService.searchAllMessages(userId: currentUser.id, query: query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                const Text('Error searching messages'),
                const SizedBox(height: 8),
                ElevatedButton(onPressed: () {}, child: const Text('Retry')),
              ],
            ),
          );
        }

        final messages = snapshot.data ?? [];

        if (messages.isEmpty) {
          return _buildNoResults();
        }

        return Column(
          children: [
            // Search summary
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Text(
                    '${messages.length} results found',
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const Spacer(),
                  // Filter options could go here
                ],
              ),
            ),
            // Results list
            Expanded(
              child: ListView.builder(
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  return _buildMessageResult(message, context);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMessageResult(Message message, BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.blue,
          ),
          child: Icon(
            _getMessageTypeIcon(message.type),
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    message.senderName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  _formatMessageTime(message.timestamp),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _buildMessageContent(message),
          ],
        ),
        subtitle: chatRoomId == null
            ? Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  'In: ${message.chatId}', // You might want to map chatId to chat name
                  style: const TextStyle(fontSize: 12),
                ),
              )
            : null,
        onTap: () {
          if (onMessageSelected != null) {
            onMessageSelected!(message);
          }
          close(context, message.id);
        },
      ),
    );
  }

  Widget _buildMessageContent(Message message) {
    final content = message.content;
    final queryLower = query.toLowerCase();
    final contentLower = content.toLowerCase();

    if (!contentLower.contains(queryLower)) {
      return Text(
        content,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14),
      );
    }

    final index = contentLower.indexOf(queryLower);
    final before = content.substring(0, index);
    final match = content.substring(index, index + query.length);
    final after = content.substring(index + query.length);

    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.black, fontSize: 14),
        children: [
          TextSpan(text: before),
          TextSpan(
            text: match,
            style: const TextStyle(
              backgroundColor: Colors.yellow,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'No results found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'Try different keywords or check your search filters',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () {
                  query = 'file:';
                },
                child: const Text('Search Files'),
              ),
              OutlinedButton(
                onPressed: () {
                  query = 'image:';
                },
                child: const Text('Search Images'),
              ),
              OutlinedButton(
                onPressed: () {
                  query = '';
                },
                child: const Text('Clear Search'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getMessageTypeIcon(MessageType type) {
    switch (type) {
      case MessageType.text:
        return Icons.message;
      case MessageType.image:
        return Icons.image;
      case MessageType.video:
        return Icons.videocam;
      case MessageType.audio:
        return Icons.audiotrack;
      case MessageType.file:
        return Icons.insert_drive_file;

      default:
        return Icons.message;
    }
  }

  String _formatMessageTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showFilterOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Search Filters',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  // Message Type Filter
                  const Text('Message Type'),
                  Wrap(
                    spacing: 8,
                    children: MessageType.values.map((type) {
                      return FilterChip(
                        label: Text(_getMessageTypeLabel(type)),
                        selected: false, // You'd manage this state
                        onSelected: (selected) {
                          // Implement filter logic
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  // Date Range Filter
                  const Text('Date Range'),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            // Show date picker for start date
                          },
                          child: const Text('Start Date'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            // Show date picker for end date
                          },
                          child: const Text('End Date'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Apply Filters Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // Apply filters and refresh search
                      },
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _getMessageTypeLabel(MessageType type) {
    switch (type) {
      case MessageType.text:
        return 'Text';
      case MessageType.image:
        return 'Images';
      case MessageType.video:
        return 'Videos';
      case MessageType.audio:
        return 'Audio';
      case MessageType.file:
        return 'Files';

      default:
        return 'Other';
    }
  }

  @override
  ThemeData appBarTheme(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.grey),
      ),
    );
  }
}
