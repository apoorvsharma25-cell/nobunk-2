import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../attendance/providers/attendance_provider.dart';

class MarkAttendanceScreen extends ConsumerStatefulWidget {
  const MarkAttendanceScreen({super.key});

  @override
  ConsumerState<MarkAttendanceScreen> createState() =>
      _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends ConsumerState<MarkAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  Map<String, AttendanceStatus> _statusMap = {};
  bool _isSaving = false;

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String _getDayName(int weekday) {
    const days = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[weekday];
  }

  List<String> _getSubjectsForDate(DateTime date) {
    final timetable = ref.read(timetableProvider).value;
    if (timetable == null) return [];
    if (date.weekday > 5) return []; // Weekend
    return timetable.getSubjectsForDay(_getDayName(date.weekday));
  }

  void _initializeStatusMap() {
    final subjects = _getSubjectsForDate(_selectedDate);
    setState(() {
      _statusMap = {
        for (final s in subjects) s: _statusMap[s] ?? AttendanceStatus.present,
      };
    });
  }

  Future<void> _save() async {
    final selected = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    if (selected.isAfter(_today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot mark attendance for future dates'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (_statusMap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No subjects to mark for this day')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final controller = ref.read(attendanceControllerProvider.notifier);
      await controller.markBulkAttendance(_selectedDate, _statusMap);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Attendance saved successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeStatusMap());
  }

  @override
  Widget build(BuildContext context) {
    final subjects = _getSubjectsForDate(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Attendance'),
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _save,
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
          // Calendar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: TableCalendar(
              firstDay: DateTime(2020),
              lastDay: _today,
              focusedDay: _selectedDate,
              selectedDayPredicate: (day) => isSameDay(day, _selectedDate),
              calendarFormat: CalendarFormat.week,
              startingDayOfWeek: StartingDayOfWeek.monday,
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
              ),
              calendarStyle: const CalendarStyle(
                selectedDecoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Color(0x556C63FF),
                  shape: BoxShape.circle,
                ),
              ),
              onDaySelected: (selectedDay, focusedDay) {
                final selected = DateTime(
                  selectedDay.year,
                  selectedDay.month,
                  selectedDay.day,
                );
                if (selected.isAfter(_today)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Future dates are not allowed for attendance'),
                    ),
                  );
                  return;
                }
                setState(() => _selectedDate = selectedDay);
                _initializeStatusMap();
              },
            ),
          ),
          // Date header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text(
                  DateFormat('EEEE, MMMM d').format(_selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (subjects.isNotEmpty) ...[
                  _QuickActionButton(
                    label: 'All Present',
                    color: AppTheme.successColor,
                    onTap: () {
                      setState(() {
                        for (final s in subjects) {
                          _statusMap[s] = AttendanceStatus.present;
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _QuickActionButton(
                    label: 'All Absent',
                    color: AppTheme.errorColor,
                    onTap: () {
                      setState(() {
                        for (final s in subjects) {
                          _statusMap[s] = AttendanceStatus.absent;
                        }
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          // Subject list
          Expanded(
            child: subjects.isEmpty
                ? _buildEmptyDay()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: subjects.length,
                    itemBuilder: (context, index) {
                      final subject = subjects[index];
                      final status =
                          _statusMap[subject] ?? AttendanceStatus.present;
                      return _SubjectToggleCard(
                        subject: subject,
                        status: status,
                        colorIndex: index,
                        onChanged: (newStatus) {
                          setState(() => _statusMap[subject] = newStatus);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDay() {
    final isWeekend = _selectedDate.weekday > 5;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isWeekend ? Icons.weekend_rounded : Icons.event_busy_rounded,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            isWeekend ? 'No classes on weekends! 🎉' : 'No subjects today',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          if (!isWeekend)
            const Text(
              'Set up your timetable to add subjects',
              style: TextStyle(color: Colors.grey),
            ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SubjectToggleCard extends StatelessWidget {
  final String subject;
  final AttendanceStatus status;
  final int colorIndex;
  final ValueChanged<AttendanceStatus> onChanged;

  const _SubjectToggleCard({
    required this.subject,
    required this.status,
    required this.colorIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isPresent = status == AttendanceStatus.present;
    final color = AppTheme.getSubjectColor(colorIndex);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    subject.substring(0, 1),
                    style: TextStyle(
                      color: color,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  subject,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // Toggle buttons
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    _StatusButton(
                      label: 'P',
                      isSelected: isPresent,
                      selectedColor: AppTheme.successColor,
                      onTap: () => onChanged(AttendanceStatus.present),
                    ),
                    _StatusButton(
                      label: 'A',
                      isSelected: !isPresent,
                      selectedColor: AppTheme.errorColor,
                      onTap: () => onChanged(AttendanceStatus.absent),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _StatusButton({
    required this.label,
    required this.isSelected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 36,
        decoration: BoxDecoration(
          color: isSelected ? selectedColor : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
