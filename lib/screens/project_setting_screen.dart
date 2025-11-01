import 'package:flutter/material.dart';
import '../models/chat_room_model.dart' show ChatRoom;
import '../models/user_model.dart';
import '../services/channel_service.dart';
import '../models/moderation_model.dart';
import '../screens/security_settings_screen.dart';

class ProjectSettingsScreen extends StatefulWidget {
  final ChatRoom chatRoom;
  final UserModel currentUser;
  final UserModel user;
  const ProjectSettingsScreen({
    super.key,
    required this.chatRoom,
    required this.currentUser,
    required this.user,
  });

  @override
  State<ProjectSettingsScreen> createState() => _ProjectSettingsScreenState();
}

class _ProjectSettingsScreenState extends State<ProjectSettingsScreen> {
  final ChannelService _channelService = ChannelService();

  late ModerationSettings _moderationSettings;
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _memberLimitController;
  late TextEditingController _deadlineController;

  bool _isLoading = false;
  bool _hasChanges = false;
  bool _isProcessing = false;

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

    // Initialize deadline controller with current deadline or empty
    _deadlineController = TextEditingController(
      text: widget.chatRoom.projectDeadline != null
          ? _formatDateForInput(widget.chatRoom.projectDeadline!)
          : '',
    );

    _nameController.addListener(_checkForChanges);
    _descriptionController.addListener(_checkForChanges);
    _memberLimitController.addListener(_checkForChanges);
    _deadlineController.addListener(_checkForChanges);
  }

  String _formatDateForInput(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _checkForChanges() {
    final hasChanges =
        _nameController.text != widget.chatRoom.name ||
        _descriptionController.text != widget.chatRoom.description ||
        _memberLimitController.text != widget.chatRoom.memberLimit.toString() ||
        _deadlineController.text !=
            (widget.chatRoom.projectDeadline != null
                ? _formatDateForInput(widget.chatRoom.projectDeadline!)
                : '');

    if (hasChanges != _hasChanges) {
      setState(() {
        _hasChanges = hasChanges;
      });
    }
  }

  Future<void> _updateProject() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      // Parse deadline if provided
      DateTime? deadline;
      if (_deadlineController.text.isNotEmpty) {
        deadline = DateTime.parse(_deadlineController.text);
      }

      await _channelService.updateProjectInfo(
        projectId: widget.chatRoom.id,
        name: _nameController.text,
        description: _descriptionController.text,
        deadline: deadline,
        projectImage: widget.chatRoom.groupImage,
      );

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Project updated successfully')));

      setState(() {
        _hasChanges = false;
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
              onPressed: _isProcessing ? null : _updateProject,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: EdgeInsets.only(right: 8),
              child: _buildSettingsList(),
            ),
    );
  }

  Widget _buildSettingsList() {
    return ListView(
      padding: const EdgeInsets.only(left: 16, top: 16, right: 8, bottom: 16),
      children: [
        // Project Information Section
        _buildSectionHeader('Project Information'),
        _buildTextField(
          controller: _nameController,
          label: 'Project Name',
          hintText: 'Enter project name',
          icon: Icons.assignment,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _descriptionController,
          label: 'Project Description',
          hintText: 'Enter project description',
          icon: Icons.description,
          maxLines: 3,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _memberLimitController,
          label: 'Team Size Limit',
          hintText: 'Maximum team members',
          icon: Icons.people,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        _buildDeadlineField(),

        const SizedBox(height: 24),

        // Project Status Section
        _buildSectionHeader('Project Status'),
        _buildStatusSelector(),

        const SizedBox(height: 24),

        // Collaboration Settings Section
        _buildSectionHeader('Collaboration Settings'),
        _buildSwitchSetting(
          title: 'Allow File Sharing',
          subtitle: 'Team members can share project files',
          value: _moderationSettings.allowFileSharing,
          onChanged: (value) =>
              _updateModerationSetting('allowFileSharing', value),
        ),
        _buildSwitchSetting(
          title: 'Allow External Links',
          subtitle: 'Team members can post external resources',
          value: _moderationSettings.allowExternalLinks,
          onChanged: (value) =>
              _updateModerationSetting('allowExternalLinks', value),
        ),
        _buildSwitchSetting(
          title: 'Allow Task Assignment',
          subtitle: 'Team members can assign tasks to each other',
          value: _moderationSettings.allowMentions,
          onChanged: (value) =>
              _updateModerationSetting('allowMentions', value),
        ),
        _buildSwitchSetting(
          title: 'Allow Team Member Invites',
          subtitle: 'Team members can invite others to this project',
          value: _moderationSettings.allowUserInvites,
          onChanged: (value) =>
              _updateModerationSetting('allowUserInvites', value),
        ),

        const SizedBox(height: 24),

        // Message Settings Section
        _buildSectionHeader('Communication Settings'),
        _buildSwitchSetting(
          title: 'Allow Message Editing',
          subtitle: 'Team members can edit their messages',
          value: _moderationSettings.allowMessageEditing,
          onChanged: (value) =>
              _updateModerationSetting('allowMessageEditing', value),
        ),
        _buildSwitchSetting(
          title: 'Allow Message Deletion',
          subtitle: 'Team members can delete their messages',
          value: _moderationSettings.allowMessageDeletion,
          onChanged: (value) =>
              _updateModerationSetting('allowMessageDeletion', value),
        ),
        _buildSwitchSetting(
          title: 'Enable Read Receipts',
          subtitle: 'Show when messages are read by team members',
          value: _moderationSettings.enableReadReceipts,
          onChanged: (value) =>
              _updateModerationSetting('enableReadReceipts', value),
        ),
        _buildSwitchSetting(
          title: 'Enable Typing Indicators',
          subtitle: 'Show when team members are typing',
          value: _moderationSettings.enableTypingIndicators,
          onChanged: (value) =>
              _updateModerationSetting('enableTypingIndicators', value),
        ),

        const SizedBox(height: 24),

        // Security Settings Section
        _buildSectionHeader('Security Settings'),
        _buildNavigationTile(
          title: 'Security & Privacy',
          subtitle: 'Configure project security and access controls',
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

        // Project Management Section
        _buildSectionHeader('Project Management'),
        _buildNavigationTile(
          title: 'Task Management',
          subtitle: 'Manage project tasks and assignments',
          icon: Icons.task,
          onTap: _showTaskManagement,
        ),
        _buildNavigationTile(
          title: 'Team Management',
          subtitle: 'Manage team members and roles',
          icon: Icons.manage_accounts,
          onTap: _showTeamManagement,
        ),
        _buildNavigationTile(
          title: 'Project Analytics',
          subtitle: 'View project progress and statistics',
          icon: Icons.analytics,
          onTap: _showProjectAnalytics,
        ),
        _buildNavigationTile(
          title: 'Export Project Data',
          subtitle: 'Export project messages and files',
          icon: Icons.description,
          onTap: _exportProjectData,
        ),

        const SizedBox(height: 24),

        // Danger Zone Section
        _buildSectionHeader('Danger Zone'),
        _buildDangerTile(
          title: 'Archive Project',
          subtitle: 'Make project read-only and archive content',
          icon: Icons.archive,
          onTap: _archiveProject,
        ),
        if (widget.chatRoom.isUserAdmin(widget.currentUser.id))
          _buildDangerTile(
            title: 'Delete Project',
            subtitle: 'Permanently delete this project and all data',
            icon: Icons.delete_forever,
            onTap: _deleteProject,
          ),

        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildDeadlineField() {
    return TextField(
      controller: _deadlineController,
      decoration: InputDecoration(
        labelText: 'Project Deadline',
        hintText: 'YYYY-MM-DD',
        prefixIcon: Icon(Icons.calendar_today),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        suffixIcon: IconButton(
          icon: Icon(Icons.clear),
          onPressed: () {
            setState(() {
              _deadlineController.clear();
              _hasChanges = true;
            });
          },
        ),
      ),
      keyboardType: TextInputType.datetime,
      onTap: () async {
        // Show date picker when field is tapped
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: widget.chatRoom.projectDeadline ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          setState(() {
            _deadlineController.text = _formatDateForInput(picked);
            _hasChanges = true;
          });
        }
      },
    );
  }

  Widget _buildStatusSelector() {
    final statuses = [
      'Planning',
      'Active',
      'On Hold',
      'Completed',
      'Cancelled',
    ];
    final currentStatus = widget.chatRoom.projectStatus;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Project Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: statuses.map((status) {
              final isSelected = status == currentStatus;
              return ChoiceChip(
                label: Text(status),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) {
                    _updateProjectStatus(status);
                  }
                },
                selectedColor: _getStatusColor(status),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Planning':
        return Colors.blue;
      case 'Active':
        return Colors.green;
      case 'On Hold':
        return Colors.orange;
      case 'Completed':
        return Colors.purple;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // ... (Keep all the other helper methods the same as in the previous version)
  // _buildSectionHeader, _buildTextField, _buildSwitchSetting, etc.

  // Add the missing helper methods that are the same as in ChannelSettingsScreen
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.purple,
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
        case 'allowMentions':
          _moderationSettings = _moderationSettings.copyWith(
            allowMentions: value,
          );
          break;
        case 'allowUserInvites':
          _moderationSettings = _moderationSettings.copyWith(
            allowUserInvites: value,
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

  Future<void> _updateProjectStatus(String status) async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _channelService.updateProjectTeamStatus(
        teamId: widget.chatRoom.id,
        status: status.toLowerCase(),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Project status updated to $status')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showTaskManagement() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Task Management'),
        content: const Text(
          'Task management features will be available in the next update.',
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

  void _showTeamManagement() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Team Management'),
        content: const Text(
          'Team management features will be available in the next update.',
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

  void _showProjectAnalytics() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Project Analytics'),
        content: const Text(
          'Project analytics features will be available in the next update.',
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

  void _exportProjectData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Project Data'),
        content: const Text(
          'Project data export feature will be available in the next update.',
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

  void _archiveProject() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Project'),
        content: const Text(
          'Are you sure you want to archive this project? Archived projects become read-only.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performArchiveProject();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _deleteProject() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Project'),
        content: const Text(
          'Are you sure you want to permanently delete this project? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performDeleteProject();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _performArchiveProject() async {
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
          content: Text('Project archived successfully'),
          backgroundColor: Colors.orange,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to archive project: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _performDeleteProject() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _channelService.deleteProject(widget.chatRoom.id);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Project deleted successfully'),
          backgroundColor: Colors.red,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete project: $e'),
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
    _deadlineController.dispose();
    super.dispose();
  }
}
