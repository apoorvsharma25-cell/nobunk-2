import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import 'package:intl/intl.dart';
import 'package:nobunk/features/auth/presentation/providers/auth_provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/semester_model.dart';
import '../../../../data/models/timetable_model.dart';
import '../../../../data/services/firestore_service.dart';
import '../../../attendance/providers/attendance_provider.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isSaving = false;

  bool get _isLocked {
    final semester = ref.read(semesterProvider).value;
    return semester?.isEditingLocked ?? false;
  }

  Future<bool> _confirmLock() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm & Lock Setup'),
        content: const Text(
          'Once confirmed, semester dates and timetable will be locked until this semester ends. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm & Lock'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _pickDate(bool isStart) async {
    if (_isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Semester setup is locked for this semester')),
      );
      return;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? DateTime.now().add(const Duration(days: 120))),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  int get _workingDays {
    if (_startDate == null || _endDate == null) return 0;
    return SemesterModel.calculateWorkingDays(_startDate!, _endDate!);
  }

  Future<void> _saveSemester() async {
    if (_isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Semester setup is locked for this semester')),
      );
      return;
    }

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select start and end dates')),
      );
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be after start date')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('Not authenticated');
      final existingSemester = ref.read(semesterProvider).value;
      final isDateRangeChanged = existingSemester != null &&
          (existingSemester.startDate.year != _startDate!.year ||
              existingSemester.startDate.month != _startDate!.month ||
              existingSemester.startDate.day != _startDate!.day ||
              existingSemester.endDate.year != _endDate!.year ||
              existingSemester.endDate.month != _endDate!.month ||
              existingSemester.endDate.day != _endDate!.day);

      // Get existing timetable to calculate lecture totals
      final timetable = ref.read(timetableProvider).value ??
          TimetableModel(
            userId: user.uid,
            schedule: {for (final day in AppConstants.weekdays) day: []},
          );
      final hasAnySubject = timetable.schedule.values.any((s) => s.isNotEmpty);
      if (!hasAnySubject) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please set up timetable before locking semester')),
        );
        return;
      }

      final confirmed = await _confirmLock();
      if (!confirmed) {
        return;
      }

      final semester = SemesterModel(
        userId: user.uid,
        startDate: _startDate!,
        endDate: _endDate!,
        totalWorkingDays: _workingDays,
        totalLecturesPerSubject: SemesterModel.calculateTotalLectures(
          _startDate!,
          _endDate!,
          timetable.schedule,
        ),
        isLocked: true,
      );

      await ref.read(firestoreServiceProvider).saveSemester(semester);

      if (isDateRangeChanged) {
        await ref.read(firestoreServiceProvider).deleteAllAttendance(user.uid);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isDateRangeChanged
                  ? '✓ Semester updated and old attendance reset'
                  : '✓ Semester saved!',
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void initState() {
    super.initState();
    // Pre-fill from existing semester if any
    final existing = ref.read(semesterProvider).value;
    if (existing != null) {
      _startDate = existing.startDate;
      _endDate = existing.endDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final semester = ref.watch(semesterProvider).value;
    final isLocked = semester?.isEditingLocked ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Semester Setup')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isLocked)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.warningColor.withOpacity(0.35)),
                ),
                child: const Text(
                  'Semester setup is locked until this semester ends.',
                  style: TextStyle(
                    color: AppTheme.warningColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            FadeInDown(
              child: _SectionCard(
                title: '📅 Semester Duration',
                subtitle: 'Set your semester start and end dates',
                child: Column(
                  children: [
                    _DatePickerTile(
                      label: 'Start Date',
                      date: _startDate,
                      onTap: () => _pickDate(true),
                    ),
                    const SizedBox(height: 12),
                    _DatePickerTile(
                      label: 'End Date',
                      date: _endDate,
                      onTap: () => _pickDate(false),
                    ),
                    if (_startDate != null && _endDate != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final twoColumns = constraints.maxWidth > 360;
                            final itemWidth = twoColumns
                                ? (constraints.maxWidth - 12) / 2
                                : constraints.maxWidth;
                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: itemWidth,
                                  child: _InfoChip(
                                    icon: Icons.calendar_month_rounded,
                                    label: 'Total Days',
                                    value:
                                        '${_endDate!.difference(_startDate!).inDays}',
                                  ),
                                ),
                                SizedBox(
                                  width: itemWidth,
                                  child: _InfoChip(
                                    icon: Icons.work_rounded,
                                    label: 'Working Days',
                                    value: '$_workingDays',
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeInUp(
              delay: const Duration(milliseconds: 100),
              child: _SectionCard(
                title: '📚 Timetable',
                subtitle: 'Configure your weekly schedule',
                child: ElevatedButton.icon(
                  onPressed:
                      isLocked ? null : () => context.push('/setup/timetable'),
                  icon: const Icon(Icons.table_chart_rounded),
                  label: const Text('Edit Timetable'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FadeInUp(
              delay: const Duration(milliseconds: 200),
              child: SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: (_isSaving || isLocked) ? null : _saveSemester,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: const Text('Confirm & Lock Semester'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go('/home'),
              child: const Text(
                'Skip for now',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              color: AppTheme.primaryColor,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  Text(
                    date != null
                        ? DateFormat('EEEE, MMMM d, yyyy').format(date!)
                        : 'Tap to select',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          date != null ? FontWeight.w600 : FontWeight.normal,
                      color: date != null ? Colors.black87 : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
