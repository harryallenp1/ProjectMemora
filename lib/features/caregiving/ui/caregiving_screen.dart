
import 'package:flutter/material.dart';

import '../domain/routine.dart';
import 'caregiving_view_model.dart';

class CaregivingScreen extends StatefulWidget {
  final CaregivingViewModel viewModel;
  final String patientName;
  final int? sectionIndex;

  const CaregivingScreen({
    super.key,
    required this.viewModel,
    required this.patientName,
    this.sectionIndex,
  });

  @override
  State<CaregivingScreen> createState() =>
      _CaregivingScreenState();
}

class _CaregivingScreenState
    extends State<CaregivingScreen> {
  int _selectedIndex = 0;

  CaregivingViewModel get vm => widget.viewModel;

  Future<void> _perform(
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  String _formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final selectedIndex =
        widget.sectionIndex ?? _selectedIndex;

    const titles = [
      'Care Circle',
      'Daily Routines',
      'Shift Handover',
    ];

    const buttonLabels = [
      'Add caregiver',
      'Add routine',
      'Add handover note',
    ];

    return AnimatedBuilder(
      animation: vm,
      builder: (context, child) {
        final pages = [
          _buildCareCircle(),
          _buildRoutines(),
          _buildHandover(),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(titles[selectedIndex]),
            automaticallyImplyLeading:
                widget.sectionIndex == null,
          ),

          body: pages[selectedIndex],

          floatingActionButton:
              FloatingActionButton.extended(
            onPressed: () {
              if (selectedIndex == 0) {
                _showCaregiverDialog();
              } else if (selectedIndex == 1) {
                _showRoutineDialog();
              } else {
                _showNoteDialog();
              }
            },
            icon: const Icon(Icons.add),
            label: Text(buttonLabels[selectedIndex]),
          ),

          bottomNavigationBar:
              widget.sectionIndex != null
                  ? null
                  : NavigationBar(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.people_outline),
                          label: 'Care Circle',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.calendar_today),
                          label: 'Routines',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.notes),
                          label: 'Handover',
                        ),
                      ],
                    ),
        );
      },
    );
  }

  // ==========================================
  // CARE CIRCLE PAGE
  // ==========================================

  Widget _buildCareCircle() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.person,
              size: 40,
            ),
            title: Text(widget.patientName),
            subtitle: Text(
              '${vm.caregivers.length} caregivers',
            ),
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'Care Team',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        if (vm.caregivers.isEmpty)
          const Text('No caregivers added yet.'),

        ...vm.caregivers.map(
          (caregiver) => Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.person_outline),
              ),
              title: Text(caregiver.name),
              subtitle: Text(caregiver.role),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // DAILY ROUTINES PAGE
  // ==========================================

  Widget _buildRoutines() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text("Today's Progress"),

                const SizedBox(height: 8),

                Text(
                  '${(vm.progress * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                LinearProgressIndicator(
                  value: vm.progress,
                ),

                const SizedBox(height: 8),

                Text(
                  '${vm.completedCount} of '
                  '${vm.todayRoutines.length} completed',
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (vm.todayRoutines.isEmpty)
          const Text('No routines scheduled today.'),

        ...vm.todayRoutines.map(
          (routine) => Card(
            child: Column(
              children: [
                CheckboxListTile(
                  value: routine.completed,

                  onChanged: (value) {
                    _perform(
                      () => vm.toggleRoutine(
                        routine,
                        value ?? false,
                      ),
                    );
                  },

                  title: Text(
                    routine.title,
                    style: TextStyle(
                      decoration: routine.completed
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),

                  subtitle: Text(
                    '${_formatTime(routine.scheduledAt)}'
                    ' • ${vm.caregiverName(routine.caregiverId)}'
                    '\n${routine.description}',
                  ),
                ),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Edit routine',
                      icon: const Icon(Icons.edit),
                      onPressed: () =>
                          _showRoutineDialog(routine),
                    ),

                    IconButton(
                      tooltip: 'Delete routine',
                      icon: const Icon(
                        Icons.delete_outline,
                      ),
                      onPressed: () =>
                          _confirmDelete(routine),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SHIFT HANDOVER PAGE
  // ==========================================

  Widget _buildHandover() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (vm.notes.isEmpty)
          const Text('No handover notes yet.'),

        ...vm.notes.map(
          (note) => Card(
            child: ListTile(
              leading: const Icon(Icons.notes),

              title: Text(
                vm.caregiverName(note.caregiverId),
              ),

              subtitle: Text(
                '${note.message}\n\n'
                '${note.createdAt.toLocal().toString().substring(0, 16)}',
              ),

              isThreeLine: true,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ADD CAREGIVER FORM
  // ==========================================

  Future<void> _showCaregiverDialog() async {
    final name = TextEditingController();
    final role = TextEditingController();

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Caregiver'),

          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Caregiver name',
                  ),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: role,
                  decoration: const InputDecoration(
                    labelText: 'Caregiver role',
                  ),
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    final caregiverName = name.text;
    final caregiverRole = role.text;

    name.dispose();
    role.dispose();

    if (accepted == true && mounted) {
      await _perform(
        () => vm.addCaregiver(
          caregiverName,
          caregiverRole,
        ),
      );
    }
  }

  // ==========================================
  // CREATE OR EDIT ROUTINE FORM
  // ==========================================

  Future<void> _showRoutineDialog([
    Routine? existing,
  ]) async {
    if (vm.caregivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a caregiver first.'),
        ),
      );
      return;
    }

    final title = TextEditingController(
      text: existing?.title ?? '',
    );

    final description = TextEditingController(
      text: existing?.description ?? '',
    );

    String caregiverId = existing?.caregiverId ??
        vm.caregivers.first.id;

    TimeOfDay time = existing == null
        ? TimeOfDay.now()
        : TimeOfDay.fromDateTime(
            existing.scheduledAt,
          );

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? 'Create Routine'
                    : 'Edit Routine',
              ),

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: title,
                      decoration: const InputDecoration(
                        labelText: 'Activity name',
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: description,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                     initialValue: caregiverId, 
                      isExpanded: true,

                      decoration: const InputDecoration(
                        labelText: 'Assign caregiver',
                      ),

                      items: vm.caregivers.map((c) {
                        return DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name),
                        );
                      }).toList(),

                      onChanged: (value) {
                        if (value != null) {
                          updateDialog(() {
                            caregiverId = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    ListTile(
                      contentPadding: EdgeInsets.zero,

                      leading: const Icon(
                        Icons.access_time,
                      ),

                      title: Text(time.format(context)),

                      trailing: const Icon(Icons.edit),

                      onTap: () async {
                        final selected =
                            await showTimePicker(
                          context: context,
                          initialTime: time,
                        );

                        if (selected != null &&
                            context.mounted) {
                          updateDialog(() {
                            time = selected;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    false,
                  ),
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    true,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    final routineTitle = title.text;
    final routineDescription = description.text;

    title.dispose();
    description.dispose();

    if (accepted == true && mounted) {
      final date =
          existing?.scheduledAt ?? DateTime.now();

      final scheduledAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      await _perform(
        () => vm.saveRoutine(
          existing: existing,
          title: routineTitle,
          description: routineDescription,
          scheduledAt: scheduledAt,
          caregiverId: caregiverId,
        ),
      );
    }
  }

  // ==========================================
  // DELETE ROUTINE CONFIRMATION
  // ==========================================

  Future<void> _confirmDelete(Routine routine) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Routine?'),

          content: Text(
            'Remove "${routine.title}"?',
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (accepted == true && mounted) {
      await _perform(
        () => vm.deleteRoutine(routine),
      );
    }
  }

  // ==========================================
  // ADD SHIFT HANDOVER NOTE
  // ==========================================

  Future<void> _showNoteDialog() async {
    if (vm.caregivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a caregiver first.'),
        ),
      );
      return;
    }

    final message = TextEditingController();

    String caregiverId = vm.caregivers.first.id;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: const Text('Add Handover Note'),

              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: caregiverId,
                      isExpanded: true,

                      decoration: const InputDecoration(
                        labelText: 'Caregiver',
                      ),

                      items: vm.caregivers.map((c) {
                        return DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name),
                        );
                      }).toList(),

                      onChanged: (value) {
                        if (value != null) {
                          updateDialog(() {
                            caregiverId = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: message,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Handover message',
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    false,
                  ),
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    true,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    final note = message.text;
    message.dispose();

    if (accepted == true && mounted) {
      await _perform(
        () => vm.addNote(caregiverId, note),
      );
    }
  }
}
