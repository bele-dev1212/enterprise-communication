import 'package:flutter/material.dart';

/// Types of mention badges
enum MentionBadgeType { unreadCount, urgent, dot, newMention }

/// Sizes for mention badges
enum MentionBadgeSize { small, medium, large }

/// Widget for displaying mention badges and indicators
class MentionBadgeWidget extends StatelessWidget {
  final int? count;
  final MentionBadgeType type;
  final MentionBadgeSize size;
  final Color? color;
  final Color? textColor;
  final bool showZero;
  final int maxCount;
  final VoidCallback? onTap;

  const MentionBadgeWidget({
    super.key,
    this.count,
    this.type = MentionBadgeType.unreadCount,
    this.size = MentionBadgeSize.medium,
    this.color,
    this.textColor,
    this.showZero = false,
    this.maxCount = 99,
    this.onTap,
  });

  /// Factory constructor for unread count badge
  factory MentionBadgeWidget.unreadCount({
    required int count,
    MentionBadgeSize size = MentionBadgeSize.medium,
    Color? color,
    Color? textColor,
    int maxCount = 99,
    VoidCallback? onTap,
  }) {
    return MentionBadgeWidget(
      count: count,
      type: MentionBadgeType.unreadCount,
      size: size,
      color: color,
      textColor: textColor,
      maxCount: maxCount,
      onTap: onTap,
    );
  }

  /// Factory constructor for urgent badge
  factory MentionBadgeWidget.urgent({
    MentionBadgeSize size = MentionBadgeSize.medium,
    VoidCallback? onTap,
  }) {
    return MentionBadgeWidget(
      type: MentionBadgeType.urgent,
      size: size,
      onTap: onTap,
    );
  }

  /// Factory constructor for dot indicator
  factory MentionBadgeWidget.dot({
    MentionBadgeSize size = MentionBadgeSize.small,
    Color? color,
    VoidCallback? onTap,
  }) {
    return MentionBadgeWidget(
      type: MentionBadgeType.dot,
      size: size,
      color: color,
      onTap: onTap,
    );
  }

  /// Factory constructor for new mention indicator
  factory MentionBadgeWidget.newMention({
    MentionBadgeSize size = MentionBadgeSize.medium,
    VoidCallback? onTap,
  }) {
    return MentionBadgeWidget(
      type: MentionBadgeType.newMention,
      size: size,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (!_shouldShowBadge) {
      return const SizedBox.shrink();
    }

    final badgeColor = color ?? _getDefaultColor(colorScheme);
    final badgeTextColor = textColor ?? _getTextColor(badgeColor);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: _getPadding,
        constraints: BoxConstraints(
          minWidth: _getMinWidth,
          minHeight: _getMinHeight,
        ),
        decoration: BoxDecoration(
          color: badgeColor,
          shape: _getShape,
          borderRadius: _getBorderRadius,
          boxShadow: [
            if (type != MentionBadgeType.dot)
              BoxShadow(
                color: badgeColor.withOpacity(0.3),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
          ],
        ),
        child: _buildContent(badgeTextColor, theme),
      ),
    );
  }

  Widget _buildContent(Color textColor, ThemeData theme) {
    switch (type) {
      case MentionBadgeType.unreadCount:
        return Text(
          _getDisplayCount,
          style: _getTextStyle(theme).copyWith(color: textColor),
          textAlign: TextAlign.center,
        );

      case MentionBadgeType.urgent:
        return Icon(
          Icons.warning_amber_rounded,
          color: textColor,
          size: _getIconSize,
        );

      case MentionBadgeType.newMention:
        return Icon(
          Icons.arrow_upward_rounded,
          color: textColor,
          size: _getIconSize,
        );

      case MentionBadgeType.dot:
        return const SizedBox.shrink();
    }
  }

  bool get _shouldShowBadge {
    switch (type) {
      case MentionBadgeType.unreadCount:
        return (count ?? 0) > 0 || showZero;
      case MentionBadgeType.urgent:
      case MentionBadgeType.dot:
      case MentionBadgeType.newMention:
        return true;
    }
  }

  String get _getDisplayCount {
    if (count == null) return '0';
    if (count! > maxCount) return '$maxCount+';
    return count.toString();
  }

  Color _getDefaultColor(ColorScheme colorScheme) {
    switch (type) {
      case MentionBadgeType.unreadCount:
        return colorScheme.primary;
      case MentionBadgeType.urgent:
        return Colors.red;
      case MentionBadgeType.dot:
        return colorScheme.primary;
      case MentionBadgeType.newMention:
        return Colors.green;
    }
  }

  Color _getTextColor(Color backgroundColor) {
    // Calculate luminance to determine text color
    final luminance = backgroundColor.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  EdgeInsetsGeometry get _getPadding {
    switch (type) {
      case MentionBadgeType.unreadCount:
        switch (size) {
          case MentionBadgeSize.small:
            return const EdgeInsets.symmetric(horizontal: 4, vertical: 2);
          case MentionBadgeSize.medium:
            return const EdgeInsets.symmetric(horizontal: 6, vertical: 2);
          case MentionBadgeSize.large:
            return const EdgeInsets.symmetric(horizontal: 8, vertical: 4);
        }
      case MentionBadgeType.urgent:
      case MentionBadgeType.newMention:
        switch (size) {
          case MentionBadgeSize.small:
            return const EdgeInsets.all(2);
          case MentionBadgeSize.medium:
            return const EdgeInsets.all(4);
          case MentionBadgeSize.large:
            return const EdgeInsets.all(6);
        }
      case MentionBadgeType.dot:
        return EdgeInsets.zero;
    }
  }

  double get _getMinWidth {
    switch (type) {
      case MentionBadgeType.unreadCount:
        switch (size) {
          case MentionBadgeSize.small:
            return 16;
          case MentionBadgeSize.medium:
            return 20;
          case MentionBadgeSize.large:
            return 24;
        }
      case MentionBadgeType.urgent:
      case MentionBadgeType.newMention:
        switch (size) {
          case MentionBadgeSize.small:
            return 12;
          case MentionBadgeSize.medium:
            return 16;
          case MentionBadgeSize.large:
            return 20;
        }
      case MentionBadgeType.dot:
        return _getMinHeight;
    }
  }

  double get _getMinHeight {
    switch (type) {
      case MentionBadgeType.unreadCount:
        switch (size) {
          case MentionBadgeSize.small:
            return 16;
          case MentionBadgeSize.medium:
            return 20;
          case MentionBadgeSize.large:
            return 24;
        }
      case MentionBadgeType.urgent:
      case MentionBadgeType.newMention:
        switch (size) {
          case MentionBadgeSize.small:
            return 12;
          case MentionBadgeSize.medium:
            return 16;
          case MentionBadgeSize.large:
            return 20;
        }
      case MentionBadgeType.dot:
        switch (size) {
          case MentionBadgeSize.small:
            return 8;
          case MentionBadgeSize.medium:
            return 12;
          case MentionBadgeSize.large:
            return 16;
        }
    }
  }

  BoxShape get _getShape {
    switch (type) {
      case MentionBadgeType.dot:
        return BoxShape.circle;
      case MentionBadgeType.unreadCount:
      case MentionBadgeType.urgent:
      case MentionBadgeType.newMention:
        return BoxShape.rectangle;
    }
  }

  BorderRadius? get _getBorderRadius {
    switch (type) {
      case MentionBadgeType.dot:
        return null;
      case MentionBadgeType.unreadCount:
      case MentionBadgeType.urgent:
      case MentionBadgeType.newMention:
        return BorderRadius.circular(_getMinHeight / 2);
    }
  }

  double get _getIconSize {
    switch (size) {
      case MentionBadgeSize.small:
        return 10;
      case MentionBadgeSize.medium:
        return 12;
      case MentionBadgeSize.large:
        return 16;
    }
  }

  TextStyle _getTextStyle(ThemeData theme) {
    switch (size) {
      case MentionBadgeSize.small:
        return theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.0,
            ) ??
            const TextStyle(fontSize: 10, fontWeight: FontWeight.bold);
      case MentionBadgeSize.medium:
        return theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.0,
            ) ??
            const TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
      case MentionBadgeSize.large:
        return theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.0,
            ) ??
            const TextStyle(fontSize: 14, fontWeight: FontWeight.bold);
    }
  }
}

/// Badge that can be attached to other widgets
class MentionAttachedBadge extends StatelessWidget {
  final Widget child;
  final MentionBadgeWidget badge;
  final Alignment alignment;
  final bool showBadge;

  const MentionAttachedBadge({
    super.key,
    required this.child,
    required this.badge,
    this.alignment = Alignment.topRight,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!showBadge) {
      return child;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: alignment.y > 0 ? null : -4,
          bottom: alignment.y < 0 ? null : -4,
          left: alignment.x > 0 ? null : -4,
          right: alignment.x < 0 ? null : -4,
          child: badge,
        ),
      ],
    );
  }
}
