import 'package:flutter/material.dart';
import '../models/user_model.dart';

class TypingIndicator extends StatelessWidget {
  final List<UserModel> typingUsers;
  final bool isVisible;
  final String currentUserId;

  const TypingIndicator({
    super.key,
    required this.typingUsers,
    required this.isVisible,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible || typingUsers.isEmpty) {
      return const SizedBox.shrink();
    }

    // Filter out current user from typing users
    final otherUsers = typingUsers
        .where((user) => user.id != currentUserId)
        .toList();

    if (otherUsers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Typing animation dots
          _buildTypingDots(),
          const SizedBox(width: 8),
          // Typing text
          _buildTypingText(otherUsers),
        ],
      ),
    );
  }

  Widget _buildTypingDots() {
    return SizedBox(
      width: 40,
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _AnimatedDot(delay: 0),
          _AnimatedDot(delay: 200),
          _AnimatedDot(delay: 400),
        ],
      ),
    );
  }

  Widget _buildTypingText(List<UserModel> users) {
    String text;

    if (users.length == 1) {
      text = '${users.first.name} is typing...';
    } else if (users.length == 2) {
      text = '${users[0].name} and ${users[1].name} are typing...';
    } else {
      text = '${users.length} people are typing...';
    }

    return Text(
      text,
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 14,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}

class _AnimatedDot extends StatefulWidget {
  final int delay;

  const _AnimatedDot({required this.delay});

  @override
  State<_AnimatedDot> createState() => _AnimatedDotState();
}

class _AnimatedDotState extends State<_AnimatedDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    // Start animation after delay
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: _animation.value,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.grey[600],
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}

// Simplified version for when you only have user names
class SimpleTypingIndicator extends StatelessWidget {
  final List<String> typingUserNames;
  final bool isVisible;

  const SimpleTypingIndicator({
    super.key,
    required this.typingUserNames,
    required this.isVisible,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible || typingUserNames.isEmpty) {
      return const SizedBox.shrink();
    }

    String text;

    if (typingUserNames.length == 1) {
      text = '${typingUserNames.first} is typing...';
    } else if (typingUserNames.length == 2) {
      text = '${typingUserNames[0]} and ${typingUserNames[1]} are typing...';
    } else {
      text = '${typingUserNames.length} people are typing...';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Simple static dots
          Row(
            children: [
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 2),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
