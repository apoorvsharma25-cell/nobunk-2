import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import 'package:nobunk/features/auth/presentation/providers/auth_provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../data/models/timetable_model.dart';
import '../../../../data/models/semester_model.dart';
import '../../../../data/services/firestore_service.dart';
import '../../../attendance/providers/attendance_provider.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  // Day -> list of subjects (can repeat for multiple slots)
  Map<String, List<String>> _schedule = {
    for (final day in AppConstants.weekdays) day: [],
  };

  bool _isSaving = false;

  bool get _isLocked {
    final semester = ref.read(semesterProvider).value;
    return semester?.isEditingLocked ?? false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final existing = ref.read(timetableProvider).value;
      if (existing != null) {
        setState(() {
          _schedule = Map<String, List<String>>.from(
            existing.schedule.map(
              (k, v) => MapEntry(k, List<String>.from(v)),
            ),
          );
        });
      }
    });
  }

  void _addSubject(String day) {
    if (_isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable is locked for this semester')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => _AddSubjectDialog(
        existingSubjects: _getAllUniqueSubjects(),
        onAdd: (subject) {
          setState(() {
            _schedule[day] = [...(_schedule[day] ?? []), subject];
          });
        },
      ),
    );
  }

  void _removeSubject(String day, int index) {
    if (_isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable is locked for this semester')),
      );
      return;
    }

    setState(() {
      _schedule[day] = List<String>.from(_schedule[day]!)..removeAt(index);
    });
  }

  List<String> _getAllUniqueSubjects() {
    final subjects = <String>{};
    for (final daySubjects in _schedule.values) {
      subjects.addAll(daySubjects);
    }
    return subjects.toList()..sort();
  }

  Future<void> _save() async {
    if (_isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable is locked for this semester')),
      );
      return;
    }

    final hasAnySubject = _schedule.values.any((list) => list.isNotEmpty);
    if (!hasAnySubject) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one subject'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('Not authenticated');

      final timetable = TimetableModel(
        userId: user.uid,
        schedule: _schedule,
      );

      await ref.read(firestoreServiceProvider).saveTimetable(timetable);

      // Recalculate semester lecture totals if semester exists
      final semester = ref.read(semesterProvider).value;
      if (semester != null) {
        final updated = SemesterModel(
          userId: user.uid,
          startDate: semester.startDate,
          endDate: semester.endDate,
          totalWorkingDays: semester.totalWorkingDays,
          totalLecturesPerSubject: SemesterModel.calculateTotalLectures(
            semester.startDate,
            semester.endDate,
            _schedule,
          ),
          isLocked: semester.isLocked,
        );
        await ref.read(firestoreServiceProvider).saveSemester(updated);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Timetable saved!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final semester = ref.watch(semesterProvider).value;
    final isLocked = semester?.isEditingLocked ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Timetable Setup'),
        actions: [
          TextButton.icon(
            onPressed: (_isSaving || isLocked) ? null : _save,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded, color: Colors.white),
            label: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isLocked)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.warningColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: AppTheme.warningColor.withOpacity(0.35)),
              ),
              child: const Text(
                'Timetable is locked until this semester ends.',
                style: TextStyle(
                  color: AppTheme.warningColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          // Instructions banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppTheme.primaryColor.withOpacity(0.08),
            child: const Text(
              '📋 Add subjects for each day. Same subject can be added multiple times for multiple periods.',
              style: TextStyle(fontSize: 13, color: AppTheme.primaryColor),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: AppConstants.weekdays.length,
              itemBuilder: (context, index) {
                final day = AppConstants.weekdays[index];
                final subjects = _schedule[day] ?? [];
                return FadeInUp(
                  delay: Duration(milliseconds: 60 * index),
                  child: _DayCard(
                    day: day,
                    subjects: subjects,
                    colorIndex: index,
                    onAddSubject: () => _addSubject(day),
                    onRemoveSubject: (i) => _removeSubject(day, i),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final String day;
  final List<String> subjects;
  final int colorIndex;
  final VoidCallback onAddSubject;
  final ValueChanged<int> onRemoveSubject;

  const _DayCard({
    required this.day,
    required this.subjects,
    required this.colorIndex,
    required this.onAddSubject,
    required this.onRemoveSubject,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getSubjectColor(colorIndex);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Day header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: color.withOpacity(0.1),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        day.substring(0, 1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    day,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${subjects.length} period${subjects.length != 1 ? 's' : ''}',
                    style: TextStyle(
                      color: color.withOpacity(0.7),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Subjects
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  if (subjects.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No classes — tap + to add',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    ...subjects.asMap().entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${entry.key + 1}',
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => onRemoveSubject(entry.key),
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: AppTheme.errorColor,
                                    size: 20,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ),
                        ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onAddSubject,
                      icon: Icon(Icons.add_rounded, color: color, size: 18),
                      label: Text(
                        'Add Subject',
                        style: TextStyle(color: color, fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: color.withOpacity(0.4)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddSubjectDialog extends StatefulWidget {
  final List<String> existingSubjects;
  final ValueChanged<String> onAdd;

  const _AddSubjectDialog({
    required this.existingSubjects,
    required this.onAdd,
  });

  @override
  State<_AddSubjectDialog> createState() => _AddSubjectDialogState();
}

class _AddSubjectDialogState extends State<_AddSubjectDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = widget.existingSubjects.toSet().toList()..sort();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Add Subject'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Subject name',
              hintText: 'e.g. Data Structures',
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) {
                widget.onAdd(v.trim());
                Navigator.pop(context);
              }
            },
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Quick add:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: suggestions
                  .map(
                    (s) => ActionChip(
                      label: Text(s),
                      onPressed: () {
                        widget.onAdd(s);
                        Navigator.pop(context);
                      },
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.08),
                      labelStyle: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 12,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_controller.text.trim().isNotEmpty) {
              widget.onAdd(_controller.text.trim());
              Navigator.pop(context);
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
