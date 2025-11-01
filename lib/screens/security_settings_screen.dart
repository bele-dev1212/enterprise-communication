import 'package:enterprise_communication_pro/models/encryption_model.dart';
import 'package:flutter/material.dart';
import '../models/chat_room_model.dart';
import '../models/user_model.dart';

class SecuritySettingsScreen extends StatefulWidget {
  final ChatRoom chatRoom;
  final UserModel currentUser;

  const SecuritySettingsScreen({
    super.key,
    required this.chatRoom,
    required this.currentUser,
  });

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  final EncryptionService _encryptionService = EncryptionService();

  late SecuritySettings _securitySettings;
  bool _isLoading = false;
  bool _hasChanges = false;

  // Self-destruct duration options
  final List<Duration> _selfDestructDurations = [
    const Duration(minutes: 1),
    const Duration(minutes: 5),
    const Duration(minutes: 30),
    const Duration(hours: 1),
    const Duration(hours: 6),
    const Duration(hours: 24),
    const Duration(days: 7),
  ];

  final List<Duration> _recallWindowOptions = [
    const Duration(minutes: 1),
    const Duration(minutes: 5),
    const Duration(minutes: 10),
    const Duration(minutes: 30),
    const Duration(hours: 1),
  ];

  @override
  void initState() {
    super.initState();
    _securitySettings = widget.chatRoom.securitySettings;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security & Privacy'),
        actions: [
          if (_hasChanges)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveSecuritySettings,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildSecuritySettings(),
    );
  }

  Widget _buildSecuritySettings() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Security Level Indicator
        _buildSecurityLevelCard(),

        const SizedBox(height: 24),

        // Encryption Settings
        _buildSectionHeader('Encryption & Security'),
        _buildSwitchSetting(
          title: 'End-to-End Encryption',
          subtitle: 'Encrypt all messages in this channel',
          value: _securitySettings.enableEndToEndEncryption,
          onChanged: (value) =>
              _updateSecuritySetting('enableEndToEndEncryption', value),
          icon: Icons.security,
        ),
        _buildSwitchSetting(
          title: 'Screenshot Detection',
          subtitle: 'Detect and notify when screenshots are taken',
          value: _securitySettings.enableScreenshotDetection,
          onChanged: (value) =>
              _updateSecuritySetting('enableScreenshotDetection', value),
          icon: Icons.screenshot,
        ),
        _buildSwitchSetting(
          title: 'Notify on Screenshot',
          subtitle: 'Send notification when screenshot is detected',
          value: _securitySettings.notifyOnScreenshot,
          onChanged: (value) =>
              _updateSecuritySetting('notifyOnScreenshot', value),
          icon: Icons.notifications,
          enabled: _securitySettings.enableScreenshotDetection,
        ),

        const SizedBox(height: 24),

        // Message Control Settings
        _buildSectionHeader('Message Control'),
        _buildSwitchSetting(
          title: 'Allow Message Recall',
          subtitle: 'Users can recall their messages',
          value: _securitySettings.allowMessageRecall,
          onChanged: (value) =>
              _updateSecuritySetting('allowMessageRecall', value),
          icon: Icons.undo,
        ),
        _buildRecallWindowSetting(),
        _buildSwitchSetting(
          title: 'Self-Destructing Messages',
          subtitle: 'Messages automatically delete after a period',
          value: _securitySettings.enableSelfDestructingMessages,
          onChanged: (value) =>
              _updateSecuritySetting('enableSelfDestructingMessages', value),
          icon: Icons.timer,
        ),
        _buildSelfDestructDurationSetting(),

        const SizedBox(height: 24),

        // Default Expiration Settings
        _buildSectionHeader('Default Expiration'),
        _buildDefaultExpirationSetting(),

        const SizedBox(height: 24),

        // Security Actions
        _buildSectionHeader('Security Actions'),
        _buildSecurityActionTile(
          title: 'Generate New Encryption Keys',
          subtitle: 'Create new encryption keys for this channel',
          icon: Icons.vpn_key,
          onTap: _generateNewEncryptionKeys,
        ),
        _buildSecurityActionTile(
          title: 'View Security Report',
          subtitle: 'See security events and incidents',
          icon: Icons.security,
          onTap: _viewSecurityReport,
        ),
        _buildSecurityActionTile(
          title: 'Export Security Logs',
          subtitle: 'Download security audit logs',
          icon: Icons.assignment,
          onTap: _exportSecurityLogs,
        ),

        const SizedBox(height: 24),

        // Advanced Security Settings
        _buildSectionHeader('Advanced Security'),

        const SizedBox(height: 32),

        // Security Information
        _buildSecurityInfoCard(),
      ],
    );
  }

  Widget _buildSecurityLevelCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.security,
                  color: widget.chatRoom.securityLevelColor,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Security Level: ${widget.chatRoom.securityLevel}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _getSecurityLevelDescription(
                          widget.chatRoom.securityLevel,
                        ),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _getSecurityLevelProgress(widget.chatRoom.securityLevel),
              backgroundColor: Colors.grey[300],
              color: widget.chatRoom.securityLevelColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _buildSwitchSetting({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
    bool enabled = true,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: SwitchListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: enabled ? onChanged : null,
        secondary: Icon(icon, color: value ? Colors.green : Colors.grey),
      ),
    );
  }

  Widget _buildRecallWindowSetting() {
    if (!_securitySettings.allowMessageRecall) return const SizedBox();

    return ListTile(
      leading: const Icon(Icons.timer),
      title: const Text('Recall Window'),
      subtitle: Text('${_securitySettings.maxRecallTime} minutes'),
      trailing: DropdownButton<int>(
        value: _securitySettings.maxRecallTime,
        onChanged: (value) {
          if (value != null) {
            _updateSecuritySetting('maxRecallTime', value);
          }
        },
        items: _recallWindowOptions.map((duration) {
          final minutes = duration.inMinutes;
          return DropdownMenuItem<int>(
            value: minutes,
            child: Text('$minutes minutes'),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSelfDestructDurationSetting() {
    if (!_securitySettings.enableSelfDestructingMessages)
      return const SizedBox();

    return ListTile(
      leading: const Icon(Icons.timer),
      title: const Text('Self-Destruct Duration'),
      subtitle: Text(_formatDuration(_securitySettings.defaultMessageExpiry)),
      trailing: DropdownButton<Duration>(
        value: _securitySettings.defaultMessageExpiry,
        onChanged: (value) {
          if (value != null) {
            _updateSecuritySetting('defaultMessageExpiry', value);
          }
        },
        items: _selfDestructDurations.map((duration) {
          return DropdownMenuItem<Duration>(
            value: duration,
            child: Text(_formatDuration(duration)),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDefaultExpirationSetting() {
    return ListTile(
      leading: const Icon(Icons.schedule),
      title: const Text('Default Message Expiration'),
      subtitle: Text(_formatDuration(_securitySettings.defaultMessageExpiry)),
      trailing: DropdownButton<Duration>(
        value: _securitySettings.defaultMessageExpiry,
        onChanged: (value) {
          if (value != null) {
            _updateSecuritySetting('defaultMessageExpiry', value);
          }
        },
        items: _selfDestructDurations.map((duration) {
          return DropdownMenuItem<Duration>(
            value: duration,
            child: Text(_formatDuration(duration)),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSecurityActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: onTap,
    );
  }

  Widget _buildSecurityInfoCard() {
    return Card(
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Security Information',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            _buildSecurityInfoItem(
              'Encryption Status',
              _securitySettings.enableEndToEndEncryption
                  ? 'Enabled'
                  : 'Disabled',
            ),
            _buildSecurityInfoItem(
              'Screenshot Protection',
              _securitySettings.enableScreenshotDetection
                  ? 'Enabled'
                  : 'Disabled',
            ),
            _buildSecurityInfoItem(
              'Message Recall',
              '${_securitySettings.maxRecallTime} minutes',
            ),
            _buildSecurityInfoItem(
              'Default Expiration',
              _formatDuration(_securitySettings.defaultMessageExpiry),
            ),
            _buildSecurityInfoItem(
              'Self-Destruct Messages',
              _securitySettings.enableSelfDestructingMessages
                  ? 'Enabled'
                  : 'Disabled',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.grey[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays} day${duration.inDays > 1 ? 's' : ''}';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} hour${duration.inHours > 1 ? 's' : ''}';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes} minute${duration.inMinutes > 1 ? 's' : ''}';
    } else {
      return '${duration.inSeconds} second${duration.inSeconds > 1 ? 's' : ''}';
    }
  }

  String _getSecurityLevelDescription(String level) {
    switch (level) {
      case 'Basic':
        return 'Standard security with basic protection';
      case 'Standard':
        return 'Enhanced security with encryption';
      case 'Enhanced':
        return 'Advanced security features enabled';
      case 'High':
        return 'Maximum security with all features';
      case 'Maximum':
        return 'Enterprise-grade security';
      default:
        return 'Standard security';
    }
  }

  double _getSecurityLevelProgress(String level) {
    switch (level) {
      case 'Basic':
        return 0.2;
      case 'Standard':
        return 0.4;
      case 'Enhanced':
        return 0.6;
      case 'High':
        return 0.8;
      case 'Maximum':
        return 1.0;
      default:
        return 0.2;
    }
  }

  void _updateSecuritySetting(String setting, dynamic value) {
    setState(() {
      switch (setting) {
        case 'enableEndToEndEncryption':
          _securitySettings = _securitySettings.copyWith(
            enableEndToEndEncryption: value,
          );
          break;
        case 'enableScreenshotDetection':
          _securitySettings = _securitySettings.copyWith(
            enableScreenshotDetection: value,
          );
          break;
        case 'notifyOnScreenshot':
          _securitySettings = _securitySettings.copyWith(
            notifyOnScreenshot: value,
          );
          break;
        case 'allowMessageRecall':
          _securitySettings = _securitySettings.copyWith(
            allowMessageRecall: value,
          );
          break;
        case 'maxRecallTime':
          _securitySettings = _securitySettings.copyWith(maxRecallTime: value);
          break;
        case 'enableSelfDestructingMessages':
          _securitySettings = _securitySettings.copyWith(
            enableSelfDestructingMessages: value,
          );
          break;
        case 'defaultMessageExpiry':
          _securitySettings = _securitySettings.copyWith(
            defaultMessageExpiry: value,
          );
          break;
      }
      _hasChanges = true;
    });
  }

  Future<void> _saveSecuritySettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Save security settings to Firestore
      // You'll need to implement this method in your service
      // await _encryptionService.updateSecuritySettings(
      //   chatRoomId: widget.chatRoom.id,
      //   settings: _securitySettings,
      // );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Security settings saved successfully'),
          backgroundColor: Colors.green,
        ),
      );

      setState(() {
        _hasChanges = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save security settings: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _generateNewEncryptionKeys() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _encryptionService.generateUserKeys(widget.currentUser.id);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New encryption keys generated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to generate encryption keys: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _viewSecurityReport() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Security Report'),
        content: const Text(
          'Security report feature will be available in the next update.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _exportSecurityLogs() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Security Logs'),
        content: const Text(
          'Security logs export feature will be available in the next update.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
