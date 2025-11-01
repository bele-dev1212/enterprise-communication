import 'package:flutter/material.dart';
import '../models/message_model.dart';

class ReactionPicker extends StatefulWidget {
  final Function(String emoji) onReactionSelected;
  final String? selectedReaction;
  final bool showRemoveOption;

  const ReactionPicker({
    super.key,
    required this.onReactionSelected,
    this.selectedReaction,
    this.showRemoveOption = true,
  });

  @override
  State<ReactionPicker> createState() => _ReactionPickerState();
}

class _ReactionPickerState extends State<ReactionPicker> {
  final List<String> _defaultEmojis = ['👍', '❤️', '😄', '😮', '😢', '🙏'];
  final List<String> _extendedEmojis = [
    '😂',
    '😍',
    '😊',
    '🥰',
    '😎',
    '🤔',
    '👏',
    '🔥',
    '💯',
    '🎉',
    '🙌',
    '❤️‍🔥',
    '🤣',
    '😭',
    '😱',
    '🤩',
    '😡',
    '🥺',
    '🙏',
    '✨',
  ];

  bool _showExtended = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Default Reactions Row
          _buildEmojiRow(_defaultEmojis),

          const SizedBox(height: 8),

          // Toggle for extended reactions
          if (!_showExtended) _buildShowMoreButton(),

          // Extended Reactions Grid
          if (_showExtended) _buildExtendedEmojis(),

          // Remove Reaction Option
          if (widget.showRemoveOption && widget.selectedReaction != null)
            _buildRemoveReactionOption(),
        ],
      ),
    );
  }

  Widget _buildEmojiRow(List<String> emojis) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: emojis.map((emoji) {
        return _buildEmojiButton(emoji);
      }).toList(),
    );
  }

  Widget _buildEmojiButton(String emoji) {
    final isSelected = widget.selectedReaction == emoji;

    return GestureDetector(
      onTap: () {
        widget.onReactionSelected(emoji);
        Navigator.pop(context);
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade50 : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: isSelected ? Border.all(color: Colors.blue, width: 2) : null,
        ),
        child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
      ),
    );
  }

  Widget _buildShowMoreButton() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showExtended = true;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'More',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.expand_more, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildExtendedEmojis() {
    return Container(
      width: 250,
      height: 120,
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: _extendedEmojis.length,
        itemBuilder: (context, index) {
          return _buildEmojiButton(_extendedEmojis[index]);
        },
      ),
    );
  }

  Widget _buildRemoveReactionOption() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        leading: const Icon(Icons.remove_circle_outline, color: Colors.grey),
        title: const Text(
          'Remove Reaction',
          style: TextStyle(color: Colors.grey),
        ),
        onTap: () {
          widget.onReactionSelected('');
          Navigator.pop(context);
        },
      ),
    );
  }
}

// Quick Reaction Bar for displaying reactions on messages
class ReactionBar extends StatelessWidget {
  final List<Reaction> reactions;
  final Function(String emoji)? onReactionTap;
  final String currentUserId;

  const ReactionBar({
    super.key,
    required this.reactions,
    this.onReactionTap,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    if (reactions.isEmpty) return const SizedBox.shrink();

    final uniqueReactions = _getGroupedReactions();

    return Container(
      margin: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: uniqueReactions.entries.map((entry) {
          return _buildReactionChip(entry.key, entry.value);
        }).toList(),
      ),
    );
  }

  Map<String, List<Reaction>> _getGroupedReactions() {
    final grouped = <String, List<Reaction>>{};

    for (final reaction in reactions) {
      if (!grouped.containsKey(reaction.emoji)) {
        grouped[reaction.emoji] = [];
      }
      grouped[reaction.emoji]!.add(reaction);
    }

    return grouped;
  }

  Widget _buildReactionChip(String emoji, List<Reaction> reactions) {
    final hasUserReaction = reactions.any((r) => r.userId == currentUserId);

    return GestureDetector(
      onTap: () => onReactionTap?.call(emoji),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: hasUserReaction ? Colors.blue.shade50 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasUserReaction ? Colors.blue : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Text(
              reactions.length.toString(),
              style: TextStyle(
                fontSize: 10,
                color: hasUserReaction ? Colors.blue : Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Quick method to show reaction picker as dialog
void showReactionPicker({
  required BuildContext context,
  required Function(String emoji) onReactionSelected,
  String? selectedReaction,
  bool showRemoveOption = true,
}) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ReactionPicker(
        onReactionSelected: onReactionSelected,
        selectedReaction: selectedReaction,
        showRemoveOption: showRemoveOption,
      ),
    ),
  );
}
