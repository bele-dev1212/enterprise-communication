import 'package:flutter/material.dart';
import '../models/chat_room_model.dart' show ChatRoom;
import '../models/user_model.dart';
import '../services/channel_service.dart';
import '../models/moderation_model.dart';
import '../screens/security_settings_screen.dart';

class ChannelSettingsScreen extends StatefulWidget {
  final ChatRoom chatRoom;
  final UserModel currentUser;
  final UserModel user;
  const ChannelSettingsScreen({
    super.key,
    required this.chatRoom,
    required this.currentUser,
    required this.user,
  });

  @override
  State<ChannelSettingsScreen> createState() => _ChannelSettingsScreenState();
}

class _ChannelSettingsScreenState extends State<ChannelSettingsScreen> {
  final ChannelService _channelService = ChannelService();

  late ModerationSettings _moderationSettings;
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _memberLimitController;

  bool _isLoading = false;
  bool _hasChanges = false;
  bool _isProcessing = false; // Add this line

  @override
  void initState() {
    super.initState();
    _moderationSettings =
        widget.chatRoom.moderationSettings as ModerationSettings;
    _nameController = TextEditingController(text: widget.chatRoom.name);
    _descriptionController = TextEditingController(
      text: widget.chatRoom.description,
    );
    _memberLimitController = TextEditingController(
      text: widget.chatRoom.memberLimit.toString(),
    );

    _nameController.addListener(_checkForChanges);
    _descriptionController.addListener(_checkForChanges);
    _memberLimitController.addListener(_checkForChanges);
  }

  void _checkForChanges() {
    final hasChanges =
        _nameController.text != widget.chatRoom.name ||
        _descriptionController.text != widget.chatRoom.description ||
        _memberLimitController.text != widget.chatRoom.memberLimit.toString();

    if (hasChanges != _hasChanges) {
      setState(() {
        _hasChanges = hasChanges;
      });
    }
  }

  Future<void> _updateChannel() async {
    if (_isProcessing) return; // Prevent multiple calls

    setState(() => _isProcessing = true);

    try {
      await _channelService.updateChannelInfo(
        channelId: widget.chatRoom.id,
        name: _nameController.text,
        description: _descriptionController.text,
        department: widget.chatRoom.settings?['department'] ?? 'General',
        channelImage: widget.chatRoom.groupImage,
      );

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Channel updated successfully')));

      setState(() {
        _hasChanges = false; // Add this to clear the changes flag
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.chatRoom.typeDisplayName} Settings'),
        actions: [
          if (_hasChanges)
            IconButton(
              icon: _isProcessing
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.save),
              onPressed: _isProcessing
                  ? null
                  : _updateChannel, // Call _updateChannel here
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              // ← ADD THIS
              padding: EdgeInsets.only(right: 8), // ← ADD RIGHT PADDING
              child: _buildSettingsList(),
            ),
    );
  }

  Widget _buildSettingsList() {
    return ListView(
      padding: const EdgeInsets.only(
        left: 16,
        top: 16,
        right: 8,
        bottom: 16,
      ), // Changed right from 16 to 8
      children: [
        // Basic Information Section
        _buildSectionHeader('Basic Information'),
        _buildTextField(
          controller: _nameController,
          label: 'Channel Name',
          hintText: 'Enter channel name',
          icon: Icons.title,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _descriptionController,
          label: 'Description',
          hintText: 'Enter channel description',
          icon: Icons.description,
          maxLines: 3,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _memberLimitController,
          label: 'Member Limit',
          hintText: 'Maximum members',
          icon: Icons.people,
          keyboardType: TextInputType.number,
        ),

        const SizedBox(height: 24),

        // Moderation Settings Section
        _buildSectionHeader('Moderation Settings'),
        _buildSwitchSetting(
          title: 'Allow Mentions',
          subtitle: 'Users can mention others with @username',
          value: _moderationSettings.allowMentions,
          onChanged: (value) =>
              _updateModerationSetting('allowMentions', value),
        ),
        _buildSwitchSetting(
          title: 'Allow File Sharing',
          subtitle: 'Users can share files in this channel',
          value: _moderationSettings.allowFileSharing,
          onChanged: (value) =>
              _updateModerationSetting('allowFileSharing', value),
        ),
        _buildSwitchSetting(
          title: 'Allow External Links',
          subtitle: 'Users can post external links',
          value: _moderationSettings.allowExternalLinks,
          onChanged: (value) =>
              _updateModerationSetting('allowExternalLinks', value),
        ),
        _buildSwitchSetting(
          title: 'Require Message Approval',
          subtitle: 'All messages require moderator approval',
          value: _moderationSettings.requireMessageApproval,
          onChanged: (value) =>
              _updateModerationSetting('requireMessageApproval', value),
        ),
        _buildSwitchSetting(
          title: 'Allow User Invites',
          subtitle: 'Users can invite others to this channel',
          value: _moderationSettings.allowUserInvites,
          onChanged: (value) =>
              _updateModerationSetting('allowUserInvites', value),
        ),
        _buildSwitchSetting(
          title: 'Admin Approval for New Members',
          subtitle: 'New members require admin approval',
          value: _moderationSettings.requireAdminApprovalForNewMembers,
          onChanged: (value) => _updateModerationSetting(
            'requireAdminApprovalForNewMembers',
            value,
          ),
        ),

        const SizedBox(height: 24),

        // Message Settings Section
        _buildSectionHeader('Message Settings'),
        _buildSwitchSetting(
          title: 'Allow Message Editing',
          subtitle: 'Users can edit their messages',
          value: _moderationSettings.allowMessageEditing,
          onChanged: (value) =>
              _updateModerationSetting('allowMessageEditing', value),
        ),
        _buildSwitchSetting(
          title: 'Allow Message Deletion',
          subtitle: 'Users can delete their messages',
          value: _moderationSettings.allowMessageDeletion,
          onChanged: (value) =>
              _updateModerationSetting('allowMessageDeletion', value),
        ),
        _buildSwitchSetting(
          title: 'Enable Read Receipts',
          subtitle: 'Show when messages are read',
          value: _moderationSettings.enableReadReceipts,
          onChanged: (value) =>
              _updateModerationSetting('enableReadReceipts', value),
        ),
        _buildSwitchSetting(
          title: 'Enable Typing Indicators',
          subtitle: 'Show when users are typing',
          value: _moderationSettings.enableTypingIndicators,
          onChanged: (value) =>
              _updateModerationSetting('enableTypingIndicators', value),
        ),

        const SizedBox(height: 24),

        // Security Settings Section
        _buildSectionHeader('Security Settings'),
        _buildNavigationTile(
          title: 'Security & Privacy',
          subtitle: 'Configure encryption and security features',
          icon: Icons.security,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SecuritySettingsScreen(
                  chatRoom: widget.chatRoom,
                  currentUser: widget.currentUser,
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 24),

        // Advanced Settings Section
        _buildSectionHeader('Advanced Settings'),
        _buildNavigationTile(
          title: 'Content Filtering',
          subtitle: 'Set up word filters and content moderation',
          icon: Icons.filter_alt,
          onTap: _showContentFilteringDialog,
        ),
        _buildNavigationTile(
          title: 'Member Management',
          subtitle: 'Manage members and roles',
          icon: Icons.manage_accounts,
          onTap: _showMemberManagement,
        ),
        _buildNavigationTile(
          title: 'Export Chat Data',
          subtitle: 'Export channel messages and data',
          icon: Icons.description,
          onTap: _exportChatData,
        ),

        const SizedBox(height: 24),

        // Danger Zone Section
        _buildSectionHeader('Danger Zone'),
        _buildDangerTile(
          title: 'Archive Channel',
          subtitle: 'Make channel read-only and archive content',
          icon: Icons.archive,
          onTap: _archiveChannel,
        ),
        if (widget.chatRoom.isUserAdmin(widget.currentUser.id))
          _buildDangerTile(
            title: 'Delete Channel',
            subtitle: 'Permanently delete this channel and all messages',
            icon: Icons.delete_forever,
            onTap: _deleteChannel,
          ),

        const SizedBox(height: 32),
      ],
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hintText,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
    );
  }

  Widget _buildSwitchSetting({
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      secondary: Icon(
        value ? Icons.check_circle : Icons.radio_button_unchecked,
        color: value ? Colors.green : Colors.grey,
      ),
    );
  }

  Widget _buildNavigationTile({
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

  Widget _buildDangerTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.red),
      title: Text(title, style: const TextStyle(color: Colors.red)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.red)),
      trailing: const Icon(Icons.arrow_forward_ios, color: Colors.red),
      onTap: onTap,
    );
  }

  void _updateModerationSetting(String setting, bool value) {
    setState(() {
      switch (setting) {
        case 'allowMentions':
          _moderationSettings = _moderationSettings.copyWith(
            allowMentions: value,
          );
          break;
        case 'allowFileSharing':
          _moderationSettings = _moderationSettings.copyWith(
            allowFileSharing: value,
          );
          break;
        case 'allowExternalLinks':
          _moderationSettings = _moderationSettings.copyWith(
            allowExternalLinks: value,
          );
          break;
        case 'requireMessageApproval':
          _moderationSettings = _moderationSettings.copyWith(
            requireMessageApproval: value,
          );
          break;
        case 'allowUserInvites':
          _moderationSettings = _moderationSettings.copyWith(
            allowUserInvites: value,
          );
          break;
        case 'requireAdminApprovalForNewMembers':
          _moderationSettings = _moderationSettings.copyWith(
            requireAdminApprovalForNewMembers: value,
          );
          break;
        case 'allowMessageEditing':
          _moderationSettings = _moderationSettings.copyWith(
            allowMessageEditing: value,
          );
          break;
        case 'allowMessageDeletion':
          _moderationSettings = _moderationSettings.copyWith(
            allowMessageDeletion: value,
          );
          break;
        case 'enableReadReceipts':
          _moderationSettings = _moderationSettings.copyWith(
            enableReadReceipts: value,
          );
          break;
        case 'enableTypingIndicators':
          _moderationSettings = _moderationSettings.copyWith(
            enableTypingIndicators: value,
          );
          break;
      }
      _hasChanges = true;
    });
  }

  void _showContentFilteringDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Content Filtering'),
        content: const Text(
          'Content filtering configuration will be available in the next update.',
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

  void _showMemberManagement() {
    // Navigate to member management screen
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Member Management'),
        content: const Text(
          'Member management features will be available in the next update.',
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

  void _exportChatData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Chat Data'),
        content: const Text(
          'Chat data export feature will be available in the next update.',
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

  void _archiveChannel() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Channel'),
        content: const Text(
          'Are you sure you want to archive this channel? Archived channels become read-only.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performArchiveChannel();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _deleteChannel() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Channel'),
        content: const Text(
          'Are you sure you want to permanently delete this channel? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performDeleteChannel();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _performArchiveChannel() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _channelService.updateProjectTeamStatus(
        teamId: widget.chatRoom.id,
        status: 'archived',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Channel archived successfully'),
          backgroundColor: Colors.orange,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to archive channel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _performDeleteChannel() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _channelService.deleteChannel(widget.chatRoom.id);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Channel deleted successfully'),
          backgroundColor: Colors.red,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete channel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _memberLimitController.dispose();
    super.dispose();
  }
}
