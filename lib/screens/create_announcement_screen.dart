import 'package:flutter/material.dart';
import '../models/announcement_model.dart';
import '../services/announcement_service.dart';
import '../models/user_model.dart';

class CreateAnnouncementScreen extends StatefulWidget {
  final UserModel currentUser;

  const CreateAnnouncementScreen({super.key, required this.currentUser});

  @override
  State<CreateAnnouncementScreen> createState() =>
      _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<CreateAnnouncementScreen> {
  final AnnouncementService _announcementService = AnnouncementService();
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  // Announcement settings
  AnnouncementType _selectedType = AnnouncementType.general;
  int _priority = 1;
  bool _isImportant = false;
  bool _isPinned = false;
  int _daysToExpire = 30;

  // Targeting
  final List<String> _selectedDepartments = [];
  final List<String> _selectedTeams = [];
  final List<String> _availableDepartments = [
    'Engineering',
    'Marketing',
    'Sales',
    'HR',
    'Design',
  ];
  final List<String> _availableTeams = [
    'Mobile',
    'Web',
    'Backend',
    'Frontend',
    'QA',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _createAnnouncement() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      print('🚀 CREATING NEW ANNOUNCEMENT...');

      final announcement = Announcement(
        id: 'announcement_${DateTime.now().millisecondsSinceEpoch}',
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        authorId: widget.currentUser.id,
        authorName: widget.currentUser.name,
        authorImageUrl: widget.currentUser.profileImage,
        createdAt: DateTime.now(),
        expiryDate: DateTime.now().add(Duration(days: _daysToExpire)),
        isPinned: _isPinned,
        targetDepartments: _selectedDepartments,
        targetTeams: _selectedTeams,
        isImportant: _isImportant,
        type: _selectedType,
        priority: _priority,
      );

      print('📝 ANNOUNCEMENT DATA:');
      print('ID: ${announcement.id}');
      print('Title: ${announcement.title}');
      print('Author: ${announcement.authorName}');
      print('Departments: ${announcement.targetDepartments}');
      print('Teams: ${announcement.targetTeams}');

      await _announcementService.createAnnouncement(announcement);

      print('✅ ANNOUNCEMENT CREATED SUCCESSFULLY IN FIRESTORE');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Announcement created successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      print('❌ ERROR CREATING ANNOUNCEMENT: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create announcement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _toggleDepartment(String department) {
    setState(() {
      if (_selectedDepartments.contains(department)) {
        _selectedDepartments.remove(department);
      } else {
        _selectedDepartments.add(department);
      }
    });
  }

  void _toggleTeam(String team) {
    setState(() {
      if (_selectedTeams.contains(team)) {
        _selectedTeams.remove(team);
      } else {
        _selectedTeams.add(team);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Announcement'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _createAnnouncement,
            tooltip: 'Create Announcement',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Title Field
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  border: OutlineInputBorder(),
                  hintText: 'Enter announcement title...',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Content Field
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(
                  labelText: 'Content *',
                  border: OutlineInputBorder(),
                  hintText: 'Enter announcement content...',
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter content';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Announcement Settings
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Announcement Settings',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Type
                      ListTile(
                        title: const Text('Type'),
                        trailing: DropdownButton<AnnouncementType>(
                          value: _selectedType,
                          items: AnnouncementType.values.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(_getTypeName(type)),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedType = value!;
                            });
                          },
                        ),
                      ),

                      // Priority
                      ListTile(
                        title: const Text('Priority'),
                        trailing: DropdownButton<int>(
                          value: _priority,
                          items: [1, 2, 3, 4, 5].map((priority) {
                            return DropdownMenuItem(
                              value: priority,
                              child: Text('Level $priority'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _priority = value!;
                            });
                          },
                        ),
                      ),

                      // Important
                      SwitchListTile(
                        title: const Text('Important Announcement'),
                        subtitle: const Text('Highlight this announcement'),
                        value: _isImportant,
                        onChanged: (value) {
                          setState(() {
                            _isImportant = value;
                          });
                        },
                      ),

                      // Pinned
                      SwitchListTile(
                        title: const Text('Pin Announcement'),
                        subtitle: const Text('Keep this at the top'),
                        value: _isPinned,
                        onChanged: (value) {
                          setState(() {
                            _isPinned = value;
                          });
                        },
                      ),

                      // Expiration
                      ListTile(
                        title: const Text('Expires In'),
                        subtitle: Text('$_daysToExpire days'),
                        trailing: DropdownButton<int>(
                          value: _daysToExpire,
                          items: [1, 7, 30, 90].map((days) {
                            return DropdownMenuItem(
                              value: days,
                              child: Text('$days days'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _daysToExpire = value!;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Department Targeting
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Target Departments',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Leave empty for company-wide announcement',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableDepartments.map((dept) {
                          final isSelected = _selectedDepartments.contains(
                            dept,
                          );
                          return FilterChip(
                            label: Text(dept),
                            selected: isSelected,
                            onSelected: (selected) => _toggleDepartment(dept),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Team Targeting
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Target Teams',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Leave empty for company-wide announcement',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableTeams.map((team) {
                          final isSelected = _selectedTeams.contains(team);
                          return FilterChip(
                            label: Text(team),
                            selected: isSelected,
                            onSelected: (selected) => _toggleTeam(team),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTypeName(AnnouncementType type) {
    switch (type) {
      case AnnouncementType.general:
        return 'General';
      case AnnouncementType.news:
        return 'News';
      case AnnouncementType.update:
        return 'Update';
      case AnnouncementType.emergency:
        return 'Emergency';
      case AnnouncementType.maintenance:
        return 'Maintenance';
      case AnnouncementType.event:
        return 'Event';
    }
  }
}
