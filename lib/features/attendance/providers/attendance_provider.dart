import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nobunk/features/auth/presentation/providers/auth_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../data/models/attendance_model.dart';
import '../../../data/models/timetable_model.dart';
import '../../../data/models/semester_model.dart';
import '../../../data/services/firestore_service.dart';

// ─── Data Providers ──────────────────────────────────────────────────────────

final timetableProvider = StreamProvider<TimetableModel?>((ref) {
  final user = ref.watch(currentUserProvider);

  if (user == null) return const Stream.empty();

  return ref.watch(firestoreServiceProvider).watchTimetable(user.uid);
});

final semesterProvider = StreamProvider<SemesterModel?>((ref) {
  final user = ref.watch(currentUserProvider);

  if (user == null) return const Stream.empty();

  return ref.watch(firestoreServiceProvider).watchSemester(user.uid);
});

final attendanceRecordsProvider = StreamProvider<List<AttendanceRecord>>((ref) {
  final user = ref.watch(currentUserProvider);

  if (user == null) return const Stream.empty();

  return ref.watch(firestoreServiceProvider).watchAllAttendance(user.uid);
});

// ─── Computed Providers ───────────────────────────────────────────────────────

final subjectSummariesProvider =
    Provider<Map<String, SubjectAttendanceSummary>>((ref) {
  final records = ref.watch(attendanceRecordsProvider).value ?? [];
  final semester = ref.watch(semesterProvider).value;

  final Map<String, int> attended = {};
  final Map<String, int> total = {};

  // Count from actual attendance records
  for (final record in records) {
    total[record.subject] = (total[record.subject] ?? 0) + 1;
    if (record.status == AttendanceStatus.present) {
      attended[record.subject] = (attended[record.subject] ?? 0) + 1;
    }
  }

  // Merge with semester expected totals for subjects with no records yet
  if (semester != null) {
    for (final entry in semester.totalLecturesPerSubject.entries) {
      if (!total.containsKey(entry.key)) {
        total[entry.key] = 0;
      }
    }
  }

  final Map<String, SubjectAttendanceSummary> summaries = {};
  for (final subject in total.keys) {
    summaries[subject] = SubjectAttendanceSummary.calculate(
      subject: subject,
      totalLectures: total[subject]!,
      attendedLectures: attended[subject] ?? 0,
    );
  }

  return summaries;
});

final overallAttendanceProvider = Provider<double>((ref) {
  final summaries = ref.watch(semesterToDateSubjectSummariesProvider);
  if (summaries.isEmpty) return 0;

  int totalLectures = 0;
  int totalAttended = 0;

  for (final s in summaries.values) {
    totalLectures += s.totalLectures;
    totalAttended += s.attendedLectures;
  }

  if (totalLectures == 0) return 0;
  return (totalAttended / totalLectures) * 100;
});

// Attendance for a specific date
final attendanceForDateProvider =
    FutureProvider.family<List<AttendanceRecord>, DateTime>((ref, date) async {
  final user = ref.watch(currentUserProvider);

  if (user == null) return [];

  return ref
      .watch(firestoreServiceProvider)
      .getAttendanceForDate(user.uid, date);
});

class MonthlySubjectTrendPoint {
  final DateTime month;
  final int attendedLectures;
  final int totalLectures;

  const MonthlySubjectTrendPoint({
    required this.month,
    required this.attendedLectures,
    required this.totalLectures,
  });

  double get percentage =>
      totalLectures == 0 ? 0 : (attendedLectures / totalLectures) * 100;
}

class SubjectMonthlyTrendSeries {
  final String subject;
  final List<MonthlySubjectTrendPoint> points;

  const SubjectMonthlyTrendSeries(
      {required this.subject, required this.points});
}

class SemesterToDatePieData {
  final int totalLectures;
  final int presentLectures;
  final int absentLectures;
  final int unmarkedLectures;

  const SemesterToDatePieData({
    required this.totalLectures,
    required this.presentLectures,
    required this.absentLectures,
    required this.unmarkedLectures,
  });
}

DateTime _monthStart(DateTime date) => DateTime(date.year, date.month);

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _dayName(int weekday) {
  switch (weekday) {
    case DateTime.monday:
      return 'Monday';
    case DateTime.tuesday:
      return 'Tuesday';
    case DateTime.wednesday:
      return 'Wednesday';
    case DateTime.thursday:
      return 'Thursday';
    case DateTime.friday:
      return 'Friday';
    case DateTime.saturday:
      return 'Saturday';
    case DateTime.sunday:
      return 'Sunday';
    default:
      return '';
  }
}

int _countSubjectLecturesInRange(
  Map<String, List<String>> schedule,
  String subject,
  DateTime start,
  DateTime end,
) {
  final startDate = _dateOnly(start);
  final endDate = _dateOnly(end);
  if (endDate.isBefore(startDate)) return 0;

  var count = 0;
  var current = startDate;

  while (!current.isAfter(endDate)) {
    final daySubjects = schedule[_dayName(current.weekday)] ?? const [];
    for (final s in daySubjects) {
      if (s == subject) count++;
    }
    current = current.add(const Duration(days: 1));
  }

  return count;
}

List<DateTime> _monthRange(DateTime startDate, DateTime endDate) {
  final start = _monthStart(startDate);
  final end = _monthStart(endDate);
  final months = <DateTime>[];
  var cursor = start;

  while (!cursor.isAfter(end)) {
    months.add(cursor);
    cursor = DateTime(cursor.year, cursor.month + 1);
  }

  return months;
}

final currentMonthSubjectSummariesProvider =
    Provider<Map<String, SubjectAttendanceSummary>>((ref) {
  final records = ref.watch(attendanceRecordsProvider).value ?? [];
  final timetable = ref.watch(timetableProvider).value;
  final semester = ref.watch(semesterProvider).value;
  final now = DateTime.now();
  final today = _dateOnly(now);
  final monthStart = DateTime(now.year, now.month, 1);
  final monthEnd = DateTime(now.year, now.month + 1, 0);

  DateTime effectiveStart = monthStart;
  DateTime effectiveEnd = monthEnd;

  if (semester != null) {
    final semesterStart = _dateOnly(semester.startDate);
    final semesterEnd = _dateOnly(semester.endDate);
    if (semesterStart.isAfter(effectiveStart)) effectiveStart = semesterStart;
    if (semesterEnd.isBefore(effectiveEnd)) effectiveEnd = semesterEnd;
  }

  final hasValidMonthWindow = !effectiveEnd.isBefore(effectiveStart);
  final conductedUntil = hasValidMonthWindow
      ? (today.isBefore(effectiveEnd) ? today : effectiveEnd)
      : effectiveStart;

  final subjects = <String>{
    ...?timetable?.allSubjects,
  };

  final Map<String, int> attended = {};

  for (final record in records) {
    final recordDate = _dateOnly(record.date);
    if (recordDate.year == now.year &&
        recordDate.month == now.month &&
        !recordDate.isBefore(effectiveStart) &&
        !recordDate.isAfter(effectiveEnd)) {
      subjects.add(record.subject);
      if (record.status == AttendanceStatus.present) {
        attended[record.subject] = (attended[record.subject] ?? 0) + 1;
      }
    }
  }

  final Map<String, SubjectAttendanceSummary> summaries = {};
  final schedule = timetable?.schedule ?? const <String, List<String>>{};

  for (final subject in (subjects.toList()..sort())) {
    final plannedThisMonth = hasValidMonthWindow
        ? _countSubjectLecturesInRange(
            schedule,
            subject,
            effectiveStart,
            effectiveEnd,
          )
        : 0;

    final conductedThisMonth =
        hasValidMonthWindow && !conductedUntil.isBefore(effectiveStart)
            ? _countSubjectLecturesInRange(
                schedule,
                subject,
                effectiveStart,
                conductedUntil,
              )
            : 0;

    summaries[subject] = SubjectAttendanceSummary.calculateMonthlyProjection(
      subject: subject,
      conductedLectures: conductedThisMonth,
      attendedLectures: attended[subject] ?? 0,
      plannedLecturesThisMonth: plannedThisMonth,
    );
  }

  return summaries;
});

final semesterToDateSubjectSummariesProvider =
    Provider<Map<String, SubjectAttendanceSummary>>((ref) {
  final records = ref.watch(attendanceRecordsProvider).value ?? [];
  final timetable = ref.watch(timetableProvider).value;
  final semester = ref.watch(semesterProvider).value;

  if (semester == null) {
    return ref.watch(subjectSummariesProvider);
  }

  final semesterStart = _dateOnly(semester.startDate);
  final semesterEnd = _dateOnly(semester.endDate);
  final today = _dateOnly(DateTime.now());
  final effectiveEnd = today.isBefore(semesterEnd) ? today : semesterEnd;

  final subjects = <String>{
    ...?timetable?.allSubjects,
  };

  final Map<String, int> attended = {};
  final Map<String, int> conductedFromRecords = {};

  for (final record in records) {
    final recordDate = _dateOnly(record.date);
    if (recordDate.isBefore(semesterStart) ||
        recordDate.isAfter(effectiveEnd)) {
      continue;
    }

    subjects.add(record.subject);
    conductedFromRecords[record.subject] =
        (conductedFromRecords[record.subject] ?? 0) + 1;
    if (record.status == AttendanceStatus.present) {
      attended[record.subject] = (attended[record.subject] ?? 0) + 1;
    }
  }

  final schedule = timetable?.schedule ?? const <String, List<String>>{};
  final canUseSchedule =
      schedule.values.any((subjectsForDay) => subjectsForDay.isNotEmpty);

  final Map<String, SubjectAttendanceSummary> summaries = {};
  for (final subject in (subjects.toList()..sort())) {
    final conductedLectures = effectiveEnd.isBefore(semesterStart)
        ? 0
        : canUseSchedule
            ? _countSubjectLecturesInRange(
                schedule,
                subject,
                semesterStart,
                effectiveEnd,
              )
            : (conductedFromRecords[subject] ?? 0);

    summaries[subject] = SubjectAttendanceSummary.calculate(
      subject: subject,
      totalLectures: conductedLectures,
      attendedLectures: attended[subject] ?? 0,
    );
  }

  return summaries;
});

final semesterToDatePieDataProvider = Provider<SemesterToDatePieData>((ref) {
  final summaries = ref.watch(semesterToDateSubjectSummariesProvider);
  final semester = ref.watch(semesterProvider).value;
  final records = ref.watch(attendanceRecordsProvider).value ?? [];

  if (summaries.isEmpty || semester == null) {
    return const SemesterToDatePieData(
      totalLectures: 0,
      presentLectures: 0,
      absentLectures: 0,
      unmarkedLectures: 0,
    );
  }

  final semesterStart = _dateOnly(semester.startDate);
  final semesterEnd = _dateOnly(semester.endDate);
  final today = _dateOnly(DateTime.now());
  final effectiveEnd = today.isBefore(semesterEnd) ? today : semesterEnd;

  final totalLectures = summaries.values.fold<int>(
    0,
    (sum, summary) => sum + summary.totalLectures,
  );

  var presentLectures = 0;
  var absentLectures = 0;

  for (final record in records) {
    final recordDate = _dateOnly(record.date);
    if (recordDate.isBefore(semesterStart) ||
        recordDate.isAfter(effectiveEnd)) {
      continue;
    }

    if (record.status == AttendanceStatus.present) {
      presentLectures++;
    } else {
      absentLectures++;
    }
  }

  final markedLectures = presentLectures + absentLectures;
  final unmarkedLectures = (totalLectures - markedLectures).clamp(0, 1 << 30);

  return SemesterToDatePieData(
    totalLectures: totalLectures,
    presentLectures: presentLectures,
    absentLectures: absentLectures,
    unmarkedLectures: unmarkedLectures,
  );
});

final semesterMonthsProvider = Provider<List<DateTime>>((ref) {
  final semester = ref.watch(semesterProvider).value;
  if (semester == null) return const [];

  return _monthRange(semester.startDate, semester.endDate);
});

final subjectMonthlyTrendProvider =
    Provider<List<SubjectMonthlyTrendSeries>>((ref) {
  final months = ref.watch(semesterMonthsProvider);
  final records = ref.watch(attendanceRecordsProvider).value ?? [];
  final timetable = ref.watch(timetableProvider).value;
  final semester = ref.watch(semesterProvider).value;

  if (months.isEmpty || semester == null) return const [];

  final today = _dateOnly(DateTime.now());
  final semesterStart = _dateOnly(semester.startDate);
  final semesterEnd = _dateOnly(semester.endDate);
  final nowMonth = _monthStart(today);
  final subjects = <String>{...?timetable?.allSubjects};
  final schedule = timetable?.schedule ?? const <String, List<String>>{};
  final canUseSchedule =
      schedule.values.any((subjectsForDay) => subjectsForDay.isNotEmpty);

  final Map<String, Map<String, Map<String, int>>> matrix = {};

  void seedSubject(String subject) {
    matrix.putIfAbsent(
      subject,
      () => {
        for (final month in months)
          '${month.year}-${month.month.toString().padLeft(2, '0')}': {
            'present': 0,
            'total': 0,
          },
      },
    );
  }

  for (final subject in subjects) {
    seedSubject(subject);
  }

  // Set conducted lectures per month from timetable schedule so the trend
  // reflects actual semester workload, even when entries are backfilled later.
  for (final subject in subjects) {
    for (final month in months) {
      final monthKey =
          '${month.year}-${month.month.toString().padLeft(2, '0')}';

      if (month.isAfter(nowMonth)) {
        matrix[subject]![monthKey]!['total'] = 0;
        continue;
      }

      final monthStart = _dateOnly(DateTime(month.year, month.month, 1));
      final monthEnd = _dateOnly(DateTime(month.year, month.month + 1, 0));

      var windowStart = monthStart;
      var windowEnd = monthEnd;
      if (windowStart.isBefore(semesterStart)) windowStart = semesterStart;
      if (windowEnd.isAfter(semesterEnd)) windowEnd = semesterEnd;
      if (windowEnd.isAfter(today)) windowEnd = today;

      final conducted = windowEnd.isBefore(windowStart)
          ? 0
          : canUseSchedule
              ? _countSubjectLecturesInRange(
                  schedule, subject, windowStart, windowEnd)
              : 0;

      matrix[subject]![monthKey]!['total'] = conducted;
    }
  }

  for (final record in records) {
    final recordDate = _dateOnly(record.date);
    if (recordDate.isBefore(semesterStart) || recordDate.isAfter(semesterEnd)) {
      continue;
    }

    final month = _monthStart(recordDate);
    if (month.isBefore(_monthStart(semester.startDate)) ||
        month.isAfter(_monthStart(semester.endDate))) {
      continue;
    }

    final monthKey = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    subjects.add(record.subject);
    seedSubject(record.subject);

    if (!canUseSchedule && !month.isAfter(nowMonth)) {
      matrix[record.subject]![monthKey]!['total'] =
          matrix[record.subject]![monthKey]!['total']! + 1;
    }

    if (record.status == AttendanceStatus.present) {
      final cell = matrix[record.subject]![monthKey]!;
      cell['present'] = cell['present']! + 1;
    }
  }

  final sortedSubjects = subjects.toList()..sort();
  return sortedSubjects.map((subject) {
    final points = months.map((month) {
      if (month.isAfter(nowMonth)) {
        return MonthlySubjectTrendPoint(
          month: month,
          attendedLectures: 0,
          totalLectures: 0,
        );
      }

      final monthKey =
          '${month.year}-${month.month.toString().padLeft(2, '0')}';
      final cell = matrix[subject]?[monthKey] ??
          const {
            'present': 0,
            'total': 0,
          };
      return MonthlySubjectTrendPoint(
        month: month,
        attendedLectures: cell['present']!,
        totalLectures: cell['total']!,
      );
    }).toList();

    return SubjectMonthlyTrendSeries(subject: subject, points: points);
  }).toList();
});

// ─── Attendance Notifier ──────────────────────────────────────────────────────

final attendanceControllerProvider =
    StateNotifierProvider<AttendanceController, AsyncValue<void>>((ref) {
  return AttendanceController(ref);
});

class AttendanceController extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  final _uuid = const Uuid();

  AttendanceController(this._ref) : super(const AsyncValue.data(null));

  Future<void> markBulkAttendance(
    DateTime date,
    Map<String, AttendanceStatus> statusMap,
  ) async {
    state = const AsyncValue.loading();
    try {
      final user = _ref.read(currentUserProvider);

      if (user == null) throw Exception('Not authenticated');
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final selectedDate = DateTime(date.year, date.month, date.day);
      if (selectedDate.isAfter(today)) {
        throw Exception('Cannot mark attendance for future dates');
      }

      final records = statusMap.entries.map((entry) {
        return AttendanceRecord(
          id: _uuid.v4(),
          date: date,
          subject: entry.key,
          status: entry.value,
          userId: user.uid,
        );
      }).toList();

      await _ref.read(firestoreServiceProvider).markBulkAttendance(records);
      state = const AsyncValue.data(null);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }
}
