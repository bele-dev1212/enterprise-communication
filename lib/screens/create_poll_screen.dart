import 'package:flutter/material.dart';
import '../models/poll_model.dart';
import '../services/poll_service.dart';
import '../models/user_model.dart';

class CreatePollScreen extends StatefulWidget {
  final UserModel currentUser;

  const CreatePollScreen({super.key, required this.currentUser});

  @override
  State<CreatePollScreen> createState() => _CreatePollScreenState();
}

class _CreatePollScreenState extends State<CreatePollScreen> {
  final PollService _pollService = PollService();
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  final TextEditingController _questionController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  // Poll settings
  bool _isMultipleChoice = false;
  bool _isAnonymous = false;
  int _daysToExpire = 7;
  PollType _selectedType = PollType.general;
  int _priority = 1;

  @override
  void dispose() {
    _questionController.dispose();
    _descriptionController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    setState(() {
      _optionControllers.add(TextEditingController());
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length > 2) {
      setState(() {
        _optionControllers.removeAt(index);
      });
    }
  }

  Future<void> _createPoll() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      // Validate options
      final options = <PollOption>[];
      for (int i = 0; i < _optionControllers.length; i++) {
        final text = _optionControllers[i].text.trim();
        if (text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please fill all option fields')),
          );
          return;
        }
        options.add(PollOption(id: 'opt_${i + 1}', text: text, votes: 0));
      }

      // Create poll
      final poll = Poll(
        id: 'poll_${DateTime.now().millisecondsSinceEpoch}',
        question: _questionController.text.trim(),
        description: _descriptionController.text.trim(),
        options: options,
        authorId: widget.currentUser.id,
        authorName: widget.currentUser.name,
        authorImageUrl: widget.currentUser.profileImage,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(Duration(days: _daysToExpire)),
        isMultipleChoice: _isMultipleChoice,
        isAnonymous: _isAnonymous,
        targetDepartments: widget.currentUser.department.split(','),
        targetTeams: widget.currentUser.teams,
        votedBy: [],
        isClosed: false,
        isPinned: false,
        type: _selectedType,
        priority: _priority,
        comments: [],
      );

      await _pollService.createPoll(poll);

      // Show success and pop
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Poll created successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true); // Return success
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create poll: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Poll'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _createPoll,
            tooltip: 'Create Poll',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Question Field
              TextFormField(
                controller: _questionController,
                decoration: const InputDecoration(
                  labelText: 'Poll Question *',
                  border: OutlineInputBorder(),
                  hintText: 'What would you like to ask?',
                ),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a question';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description Field
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  border: OutlineInputBorder(),
                  hintText: 'Add more context about this poll...',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Poll Options
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Poll Options *',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Add at least 2 options',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                      ..._optionControllers.asMap().entries.map((entry) {
                        final index = entry.key;
                        final controller = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: controller,
                                  decoration: InputDecoration(
                                    labelText: 'Option ${index + 1}',
                                    border: const OutlineInputBorder(),
                                    hintText: 'Enter option text...',
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Required';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              if (_optionControllers.length > 2)
                                IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _removeOption(index),
                                ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _addOption,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add, size: 18),
                            SizedBox(width: 4),
                            Text('Add Option'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Poll Settings
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Poll Settings',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Multiple Choice
                      SwitchListTile(
                        title: const Text('Allow Multiple Selections'),
                        subtitle: const Text(
                          'Users can select more than one option',
                        ),
                        value: _isMultipleChoice,
                        onChanged: (value) {
                          setState(() {
                            _isMultipleChoice = value;
                          });
                        },
                      ),

                      // Anonymous
                      SwitchListTile(
                        title: const Text('Anonymous Poll'),
                        subtitle: const Text('Hide who voted for what'),
                        value: _isAnonymous,
                        onChanged: (value) {
                          setState(() {
                            _isAnonymous = value;
                          });
                        },
                      ),

                      // Expiration
                      ListTile(
                        title: const Text('Expires In'),
                        subtitle: Text('$_daysToExpire days'),
                        trailing: DropdownButton<int>(
                          value: _daysToExpire,
                          items: [1, 3, 7, 14, 30].map((days) {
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

                      // Poll Type
                      ListTile(
                        title: const Text('Poll Type'),
                        trailing: DropdownButton<PollType>(
                          value: _selectedType,
                          items: PollType.values.map((type) {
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
                        subtitle: const Text(
                          'Higher priority polls appear first',
                        ),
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

  String _getTypeName(PollType type) {
    switch (type) {
      case PollType.general:
        return 'General';
      case PollType.feedback:
        return 'Feedback';
      case PollType.decision:
        return 'Decision';
      case PollType.event:
        return 'Event';
      case PollType.survey:
        return 'Survey';
      case PollType.trivia:
        return 'Trivia';
    }
  }
}
