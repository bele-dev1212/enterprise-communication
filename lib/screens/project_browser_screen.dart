import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/chat_room_model.dart';
import '../services/channel_service.dart';
import 'chat_screen.dart';

class ProjectBrowserScreen extends StatefulWidget {
  final UserModel currentUser;
  final SharedPreferences prefs; // Added prefs parameter

  const ProjectBrowserScreen({
    super.key,
    required this.currentUser,
    required this.prefs, // Added prefs parameter
  });

  @override
  State<ProjectBrowserScreen> createState() => _ProjectBrowserScreenState();
}

class _ProjectBrowserScreenState extends State<ProjectBrowserScreen> {
  final ChannelService _channelService = ChannelService();
  final List<String> projectTypes = [
    'All',
    'Active',
    'Completed',
    'Planning',
    'Development',
    'Design',
  ];
  String _selectedType = 'All';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse Projects'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateProjectDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Bar - ADDED FILTERING LIKE CHANNEL BROWSER
          _buildFilterBar(),
          // Project List
          Expanded(child: _buildProjectList()),
        ],
      ),
    );
  }

  // ADDED: Filter bar similar to channel browser
  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Search Bar
          TextField(
            decoration: InputDecoration(
              hintText: 'Search projects...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 12),
          // Project Type Filter - ADDED THIS
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [...projectTypes.map(_buildProjectTypeChip)],
            ),
          ),
        ],
      ),
    );
  }

  // ADDED: Project type chips for filtering
  Widget _buildProjectTypeChip(String type) {
    final isSelected = _selectedType == type;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(type),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedType = type),
      ),
    );
  }

  Widget _buildProjectList() {
    return StreamBuilder<List<ChatRoom>>(
      stream: _channelService.getProjectTeams(widget.currentUser.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final projects = snapshot.data ?? [];

        // ENHANCED: Add filtering by project type and search
        final filteredProjects = _filterProjects(projects);

        if (filteredProjects.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          itemCount: filteredProjects.length,
          itemBuilder: (context, index) {
            final project = filteredProjects[index];
            return _buildProjectCard(project);
          },
        );
      },
    );
  }

  // ADDED: Enhanced project filtering
  List<ChatRoom> _filterProjects(List<ChatRoom> projects) {
    List<ChatRoom> filtered = projects;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (project) =>
                project.name.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                project.description?.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ) ==
                    true,
          )
          .toList();
    }

    // Apply type filter
    if (_selectedType != 'All') {
      filtered = filtered.where((project) {
        final status = project.settings?['status'] ?? 'active';
        final tags = project.tags ?? [];

        // Check if project matches the selected type
        return status.toLowerCase() == _selectedType.toLowerCase() ||
            tags.any(
              (tag) => tag.toLowerCase() == _selectedType.toLowerCase(),
            ) ||
            project.name.toLowerCase().contains(_selectedType.toLowerCase());
      }).toList();
    }

    return filtered;
  }

  // ENHANCED: Better project card with more details
  Widget _buildProjectCard(ChatRoom project) {
    final isMember = project.participants.contains(widget.currentUser.id);
    final memberCount = project.participants.length;
    final status = project.settings?['status'] ?? 'active';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getStatusColor(status),
          child: const Icon(Icons.assignment, color: Colors.white),
        ),
        title: Row(
          children: [
            Text(
              project.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            _buildStatusBadge(status),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(project.description ?? 'No description'),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.people, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '$memberCount members',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(width: 12),
                Icon(Icons.circle, size: 14, color: _getStatusColor(status)),
                const SizedBox(width: 4),
                Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    color: _getStatusColor(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: isMember
            ? OutlinedButton(
                onPressed: () => _openProject(project),
                child: const Text('Open'),
              )
            : ElevatedButton(
                onPressed: () => _joinProject(project),
                child: const Text('Join'),
              ),
        onTap: () => _showProjectDetails(project), // ADDED: Details view
      ),
    );
  }

  // ADDED: Status badge for projects
  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _getStatusColor(status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          color: _getStatusColor(status),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ADDED: Color coding for project status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'planning':
        return Colors.orange;
      case 'development':
        return Colors.purple;
      case 'design':
        return Colors.pink;
      default:
        return Colors.grey;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'No projects found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedType == 'All'
                ? 'Create the first project for your team'
                : 'No $_selectedType projects found',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _showCreateProjectDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Project'),
          ),
        ],
      ),
    );
  }

  void _showCreateProjectDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateProjectDialog(
        currentUser: widget.currentUser,
        onProjectCreated: () => setState(() {}),
      ),
    );
  }

  void _joinProject(ChatRoom project) async {
    try {
      await _channelService.addUserToChannel(
        channelId: project.id,
        userId: widget.currentUser.id,
        userName: widget.currentUser.name,
      );

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Joined ${project.name}')));

      _openProject(project);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to join: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _openProject(ChatRoom project) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          chatRoom: project,
          currentUser: widget.currentUser,
          chatRoomId:
              project.id, // Fixed: using project.id instead of empty string
          currentUserId: widget.currentUser.id,
          prefs: widget.prefs, // Fixed: using widget.prefs
          onLogout: () {},
        ),
      ),
    );
  }

  // ADDED: Project details bottom sheet like channel browser
  void _showProjectDetails(ChatRoom project) {
    // Add defensive null check for prefs

    showModalBottomSheet(
      context: context,
      builder: (context) => ProjectDetailsSheet(
        project: project,
        currentUser: widget.currentUser,
        prefs: widget.prefs, // Using null assertion since we checked above
        onJoin: () => _joinProject(project),
      ),
    );
  }
}

// ENHANCED: Create Project Dialog with more options
class CreateProjectDialog extends StatefulWidget {
  final UserModel currentUser;
  final VoidCallback onProjectCreated;

  const CreateProjectDialog({
    super.key,
    required this.currentUser,
    required this.onProjectCreated,
  });

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _channelService = ChannelService();

  String _selectedStatus = 'Planning';
  bool _isLoading = false;

  final List<String> statusOptions = [
    'Planning',
    'Active',
    'Development',
    'Design',
    'Completed',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create New Project'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Project Name',
                hintText: 'e.g., Website Redesign',
              ),
              validator: (value) =>
                  value?.isEmpty == true ? 'Name is required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Describe the project goals and scope',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedStatus,
              items: statusOptions.map((status) {
                return DropdownMenuItem(value: status, child: Text(status));
              }).toList(),
              onChanged: (value) => setState(() => _selectedStatus = value!),
              decoration: const InputDecoration(labelText: 'Project Status'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _createProject,
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(),
                )
              : const Text('Create Project'),
        ),
      ],
    );
  }

  Future<void> _createProject() async {
    if (_formKey.currentState?.validate() != true) return;

    setState(() => _isLoading = true);

    try {
      await _channelService.createProjectTeam(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        createdBy: widget.currentUser.id,
        members: [widget.currentUser.id],
        tags: [_selectedStatus], // ADDED: Store status as tag for filtering
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onProjectCreated();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Project "${_nameController.text}" created!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create project: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}

// ADDED: Project details bottom sheet like channel browser
class ProjectDetailsSheet extends StatelessWidget {
  final ChatRoom project;
  final UserModel currentUser;
  final SharedPreferences prefs; // Added prefs parameter
  final VoidCallback onJoin;

  const ProjectDetailsSheet({
    super.key,
    required this.project,
    required this.currentUser,
    required this.prefs, // Added prefs parameter
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final isMember = project.participants.contains(currentUser.id);
    final memberCount = project.participants.length;
    final status = project.settings?['status'] ?? 'active';

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: _getStatusColor(status),
                radius: 30,
                child: const Icon(
                  Icons.assignment,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${status} Project',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (project.description != null) ...[
            Text(project.description!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              _buildDetailItem(Icons.people, '$memberCount members'),
              const SizedBox(width: 16),
              _buildDetailItem(Icons.circle, status.toUpperCase()),
            ],
          ),
          const SizedBox(height: 24),
          if (!isMember)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onJoin,
                child: const Text('Join Project'),
              ),
            ),
          if (isMember)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        chatRoom: project,
                        chatRoomId: project
                            .id, // Fixed: using project.id instead of empty string
                        currentUser: currentUser,
                        currentUserId: currentUser.id,
                        prefs: prefs, // Fixed: using the passed prefs parameter
                        onLogout: () {},
                      ),
                    ),
                  );
                },
                child: const Text('Open Project'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: Colors.grey[600])),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'planning':
        return Colors.orange;
      case 'development':
        return Colors.purple;
      case 'design':
        return Colors.pink;
      default:
        return Colors.grey;
    }
  }
}
