import 'package:enterprise_communication_pro/enums/mention_enums.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/entities/mention.dart';

/// Callbacks for mention item interactions
class MentionItemCallbacks {
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onMarkRead;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;
  final VoidCallback? onShare;

  const MentionItemCallbacks({
    this.onTap,
    this.onLongPress,
    this.onAvatarTap,
    this.onMarkRead,
    this.onReply,
    this.onDelete,
    this.onShare,
  });
}

/// Widget for displaying a single mention item
class MentionItemWidget extends StatelessWidget {
  final Mention mention;
  final MentionItemCallbacks callbacks;
  final bool showChannel;
  final bool showActions;
  final bool compactMode;
  final bool isSelected;

  const MentionItemWidget({
    super.key,
    required this.mention,
    required this.callbacks,
    this.showChannel = true,
    this.showActions = true,
    this.compactMode = false,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getBackgroundColor(theme, colorScheme),
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: colorScheme.primary, width: 2)
            : null,
        boxShadow: [
          if (!mention.isRead && !compactMode)
            BoxShadow(
              color: colorScheme.primary.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: callbacks.onTap,
          onLongPress: callbacks.onLongPress,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: compactMode
                ? const EdgeInsets.all(12)
                : const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with sender info and timestamp
                _buildHeader(context, theme),

                const SizedBox(height: 8),

                // Message preview
                _buildMessagePreview(context, theme),

                if (showChannel && !compactMode) ...[
                  const SizedBox(height: 8),
                  _buildChannelInfo(context),
                ],

                if (showActions &&
                    !compactMode &&
                    mention.availableActions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildActionButtons(context),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        // Avatar with online indicator
        _buildAvatar(context),

        const SizedBox(width: 12),

        // Sender info and timestamp
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSenderInfo(context, theme),
              if (!compactMode) _buildTimestamp(context),
            ],
          ),
        ),

        // Urgent and unread indicators
        if (!compactMode) _buildStatusIndicators(context),
      ],
    );
  }

  Widget _buildAvatar(BuildContext context) {
    return GestureDetector(
      onTap: callbacks.onAvatarTap,
      child: Stack(
        children: [
          CircleAvatar(
            radius: compactMode ? 16 : 20,
            backgroundImage: mention.sender.avatarUrl != null
                ? NetworkImage(mention.sender.avatarUrl!)
                : null,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: mention.sender.avatarUrl == null
                ? Text(
                    mention.sender.initials,
                    style: TextStyle(
                      fontSize: compactMode ? 10 : 12,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  )
                : null,
          ),

          // Online indicator
          if (mention.sender.isAvailable)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: compactMode ? 8 : 10,
                height: compactMode ? 8 : 10,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSenderInfo(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: Text(
            mention.sender.name,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: mention.isRead ? FontWeight.normal : FontWeight.bold,
              color: mention.isRead
                  ? theme.colorScheme.onSurface.withOpacity(0.7)
                  : theme.colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        if (compactMode) ...[
          const SizedBox(width: 8),
          _buildTimestamp(context),
        ],
      ],
    );
  }

  Widget _buildTimestamp(BuildContext context) {
    return Text(
      mention.timeAgo,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
      ),
    );
  }

  Widget _buildStatusIndicators(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mention.isUrgent)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Text(
              'URGENT',
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: Colors.red,
                letterSpacing: 0.5,
              ),
            ),
          ),

        if (mention.isUrgent) const SizedBox(width: 4),

        if (!mention.isRead)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }

  Widget _buildMessagePreview(BuildContext context, ThemeData theme) {
    // You need to get the current user ID from somewhere (provider, cubit, etc.)
    final currentUserId = FirebaseAuth
        .instance
        .currentUser
        ?.uid; // TODO: Get from your auth system

    final messageContext = mention.getMessageContextForUser(currentUserId!);
    final messagePreview = messageContext['fullDisplay'] as String;

    return Text(
      messagePreview,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: mention.isRead
            ? theme.colorScheme.onSurface.withOpacity(0.8)
            : theme.colorScheme.onSurface,
        fontWeight: mention.isRead ? FontWeight.normal : FontWeight.w500,
      ),
      maxLines: compactMode ? 1 : 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildChannelInfo(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.tag,
          size: 12,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        ),
        const SizedBox(width: 4),
        Text(
          mention.channelName,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            mention.displayType,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final availableActions = mention.availableActions;

    return Row(
      children: [
        if (availableActions.contains(MentionAction.reply) &&
            callbacks.onReply != null)
          _buildActionButton(context, Icons.reply, 'Reply', callbacks.onReply!),

        if (availableActions.contains(MentionAction.markRead) &&
            !mention.isRead &&
            callbacks.onMarkRead != null) ...[
          if (availableActions.contains(MentionAction.reply))
            const SizedBox(width: 12),
          _buildActionButton(
            context,
            Icons.mark_email_read,
            'Mark Read',
            callbacks.onMarkRead!,
          ),
        ],

        if (availableActions.contains(MentionAction.share) &&
            callbacks.onShare != null) ...[
          if (availableActions.contains(MentionAction.reply) ||
              (availableActions.contains(MentionAction.markRead) &&
                  !mention.isRead))
            const SizedBox(width: 12),
          _buildActionButton(context, Icons.share, 'Share', callbacks.onShare!),
        ],

        const Spacer(),

        if (availableActions.contains(MentionAction.delete) &&
            callbacks.onDelete != null)
          _buildActionButton(
            context,
            Icons.delete_outline,
            'Delete',
            callbacks.onDelete!,
            isDestructive: true,
          ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool isDestructive = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        color: isDestructive
            ? colorScheme.error
            : colorScheme.onSurface.withOpacity(0.6),
        padding: const EdgeInsets.all(4),
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        splashRadius: 16,
      ),
    );
  }

  Color _getBackgroundColor(ThemeData theme, ColorScheme colorScheme) {
    if (isSelected) {
      return colorScheme.primary.withOpacity(0.05);
    }

    if (!mention.isRead) {
      return colorScheme.primary.withOpacity(0.03);
    }

    return theme.cardTheme.color ?? colorScheme.surface;
  }
}

/// Compact version of mention item for list views
class CompactMentionItemWidget extends StatelessWidget {
  final Mention mention;
  final VoidCallback onTap;

  const CompactMentionItemWidget({
    super.key,
    required this.mention,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MentionItemWidget(
      mention: mention,
      callbacks: MentionItemCallbacks(onTap: onTap),
      compactMode: true,
      showChannel: false,
      showActions: false,
    );
  }
}

/// Selected state version of mention item
class SelectedMentionItemWidget extends StatelessWidget {
  final Mention mention;
  final MentionItemCallbacks callbacks;

  const SelectedMentionItemWidget({
    super.key,
    required this.mention,
    required this.callbacks,
  });

  @override
  Widget build(BuildContext context) {
    return MentionItemWidget(
      mention: mention,
      callbacks: callbacks,
      isSelected: true,
    );
  }
}
