import 'package:flutter/material.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

class SecurityIndicator extends StatelessWidget {
  final Message? message;
  final ChatRoom? chatRoom;
  final SecurityIndicatorSize size;
  final bool showText;
  final VoidCallback? onTap;

  const SecurityIndicator({
    super.key,
    this.message,
    this.chatRoom,
    this.size = SecurityIndicatorSize.medium,
    this.showText = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final securityStatus = _getSecurityStatus();
    final securityLevel = _getSecurityLevel();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: _getPadding(),
        decoration: BoxDecoration(
          color: _getBackgroundColor(securityLevel),
          borderRadius: BorderRadius.circular(_getBorderRadius()),
          border: Border.all(color: _getBorderColor(securityLevel), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getSecurityIcon(securityStatus),
              size: _getIconSize(),
              color: _getIconColor(securityLevel),
            ),
            if (showText) ...[
              SizedBox(width: _getSpacing()),
              Text(
                _getSecurityText(securityStatus),
                style: TextStyle(
                  fontSize: _getFontSize(),
                  fontWeight: FontWeight.w600,
                  color: _getTextColor(securityLevel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getSecurityStatus() {
    if (message != null) {
      return message!.securityStatus;
    } else if (chatRoom != null) {
      return chatRoom!.securityLevel;
    }
    return 'Standard';
  }

  String _getSecurityLevel() {
    if (message != null) {
      return message!.securityStatus;
    } else if (chatRoom != null) {
      return chatRoom!.securityLevel;
    }
    return 'Standard';
  }

  IconData _getSecurityIcon(String status) {
    switch (status) {
      case 'Recalled':
        return Icons.undo;
      case 'Expired':
        return Icons.timer_off;
      case 'Destroyed':
        return Icons.delete_forever;
      case 'Screenshot Detected':
        return Icons.screenshot;
      case 'Encrypted':
        return Icons.security;
      case 'Maximum':
        return Icons.verified_user;
      case 'High':
        return Icons.security;
      case 'Enhanced':
        return Icons.enhanced_encryption;
      case 'Standard':
        return Icons.lock;
      case 'Basic':
        return Icons.lock_open;
      default:
        return Icons.lock;
    }
  }

  String _getSecurityText(String status) {
    switch (status) {
      case 'Recalled':
        return 'Recalled';
      case 'Expired':
        return 'Expired';
      case 'Destroyed':
        return 'Destroyed';
      case 'Screenshot Detected':
        return 'Screenshot';
      case 'Encrypted':
        return 'Encrypted';
      case 'Maximum':
        return 'Maximum Security';
      case 'High':
        return 'High Security';
      case 'Enhanced':
        return 'Enhanced Security';
      case 'Standard':
        return 'Standard Security';
      case 'Basic':
        return 'Basic Security';
      default:
        return status;
    }
  }

  Color _getBackgroundColor(String level) {
    switch (level) {
      case 'Recalled':
      case 'Expired':
      case 'Destroyed':
        return Colors.grey[100]!;
      case 'Screenshot Detected':
        return Colors.orange[50]!;
      case 'Encrypted':
      case 'Maximum':
        return Colors.green[50]!;
      case 'High':
        return Colors.blue[50]!;
      case 'Enhanced':
        return Colors.cyan[50]!;
      case 'Standard':
        return Colors.grey[50]!;
      case 'Basic':
        return Colors.grey[100]!;
      default:
        return Colors.grey[50]!;
    }
  }

  Color _getBorderColor(String level) {
    switch (level) {
      case 'Recalled':
      case 'Expired':
      case 'Destroyed':
        return Colors.grey[300]!;
      case 'Screenshot Detected':
        return Colors.orange[200]!;
      case 'Encrypted':
      case 'Maximum':
        return Colors.green[200]!;
      case 'High':
        return Colors.blue[200]!;
      case 'Enhanced':
        return Colors.cyan[200]!;
      case 'Standard':
        return Colors.grey[300]!;
      case 'Basic':
        return Colors.grey[400]!;
      default:
        return Colors.grey[300]!;
    }
  }

  Color _getIconColor(String level) {
    switch (level) {
      case 'Recalled':
      case 'Expired':
      case 'Destroyed':
        return Colors.grey;
      case 'Screenshot Detected':
        return Colors.orange;
      case 'Encrypted':
      case 'Maximum':
        return Colors.green;
      case 'High':
        return Colors.blue;
      case 'Enhanced':
        return Colors.cyan;
      case 'Standard':
        return Colors.grey;
      case 'Basic':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  Color _getTextColor(String level) {
    switch (level) {
      case 'Recalled':
      case 'Expired':
      case 'Destroyed':
        return Colors.grey;
      case 'Screenshot Detected':
        return Colors.orange[800]!;
      case 'Encrypted':
      case 'Maximum':
        return Colors.green[800]!;
      case 'High':
        return Colors.blue[800]!;
      case 'Enhanced':
        return Colors.cyan[800]!;
      case 'Standard':
        return Colors.grey[800]!;
      case 'Basic':
        return Colors.grey[600]!;
      default:
        return Colors.grey[800]!;
    }
  }

  double _getIconSize() {
    switch (size) {
      case SecurityIndicatorSize.small:
        return 12;
      case SecurityIndicatorSize.medium:
        return 16;
      case SecurityIndicatorSize.large:
        return 20;
    }
  }

  double _getFontSize() {
    switch (size) {
      case SecurityIndicatorSize.small:
        return 10;
      case SecurityIndicatorSize.medium:
        return 12;
      case SecurityIndicatorSize.large:
        return 14;
    }
  }

  EdgeInsets _getPadding() {
    switch (size) {
      case SecurityIndicatorSize.small:
        return const EdgeInsets.symmetric(horizontal: 6, vertical: 2);
      case SecurityIndicatorSize.medium:
        return const EdgeInsets.symmetric(horizontal: 8, vertical: 4);
      case SecurityIndicatorSize.large:
        return const EdgeInsets.symmetric(horizontal: 12, vertical: 6);
    }
  }

  double _getBorderRadius() {
    switch (size) {
      case SecurityIndicatorSize.small:
        return 4;
      case SecurityIndicatorSize.medium:
        return 6;
      case SecurityIndicatorSize.large:
        return 8;
    }
  }

  double _getSpacing() {
    switch (size) {
      case SecurityIndicatorSize.small:
        return 4;
      case SecurityIndicatorSize.medium:
        return 6;
      case SecurityIndicatorSize.large:
        return 8;
    }
  }
}

enum SecurityIndicatorSize { small, medium, large }

// Security Badge for quick status display
class SecurityBadge extends StatelessWidget {
  final String status;
  final SecurityBadgeSize size;

  const SecurityBadge({
    super.key,
    required this.status,
    this.size = SecurityBadgeSize.medium,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: _getPadding(),
      decoration: BoxDecoration(
        color: _getColor().withOpacity(0.1),
        borderRadius: BorderRadius.circular(_getBorderRadius()),
        border: Border.all(color: _getColor().withOpacity(0.3), width: 1),
      ),
      child: Icon(_getIcon(), size: _getIconSize(), color: _getColor()),
    );
  }

  Color _getColor() {
    switch (status) {
      case 'encrypted':
        return Colors.green;
      case 'expired':
        return Colors.orange;
      case 'recalled':
        return Colors.red;
      case 'screenshot':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getIcon() {
    switch (status) {
      case 'encrypted':
        return Icons.security;
      case 'expired':
        return Icons.timer_off;
      case 'recalled':
        return Icons.undo;
      case 'screenshot':
        return Icons.screenshot;
      default:
        return Icons.lock;
    }
  }

  double _getIconSize() {
    switch (size) {
      case SecurityBadgeSize.small:
        return 12;
      case SecurityBadgeSize.medium:
        return 16;
      case SecurityBadgeSize.large:
        return 20;
    }
  }

  EdgeInsets _getPadding() {
    switch (size) {
      case SecurityBadgeSize.small:
        return const EdgeInsets.all(2);
      case SecurityBadgeSize.medium:
        return const EdgeInsets.all(4);
      case SecurityBadgeSize.large:
        return const EdgeInsets.all(6);
    }
  }

  double _getBorderRadius() {
    switch (size) {
      case SecurityBadgeSize.small:
        return 3;
      case SecurityBadgeSize.medium:
        return 4;
      case SecurityBadgeSize.large:
        return 6;
    }
  }
}

enum SecurityBadgeSize { small, medium, large }
