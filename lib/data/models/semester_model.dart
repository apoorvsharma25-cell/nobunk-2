import 'package:cloud_firestore/cloud_firestore.dart';

class SemesterModel {
  final String userId;
  final DateTime startDate;
  final DateTime endDate;
  final int totalWorkingDays;
  final Map<String, int> totalLecturesPerSubject;
  final bool isLocked;

  SemesterModel({
    required this.userId,
    required this.startDate,
    required this.endDate,
    required this.totalWorkingDays,
    required this.totalLecturesPerSubject,
    this.isLocked = false,
  });

  factory SemesterModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final lecturesData =
        data['totalLecturesPerSubject'] as Map<String, dynamic>? ?? {};
    return SemesterModel(
      userId: data['userId'] as String? ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      totalWorkingDays: data['totalWorkingDays'] as int? ?? 0,
      totalLecturesPerSubject: lecturesData.map(
        (key, value) => MapEntry(key, value as int),
      ),
      isLocked: data['isLocked'] as bool? ?? false,
    );
  }

  factory SemesterModel.fromMap(Map<String, dynamic> map) {
    final lecturesData =
        map['totalLecturesPerSubject'] as Map<String, dynamic>? ?? {};
    return SemesterModel(
      userId: map['userId'] as String? ?? '',
      startDate: map['startDate'] is Timestamp
          ? (map['startDate'] as Timestamp).toDate()
          : DateTime.parse(map['startDate'] as String),
      endDate: map['endDate'] is Timestamp
          ? (map['endDate'] as Timestamp).toDate()
          : DateTime.parse(map['endDate'] as String),
      totalWorkingDays: map['totalWorkingDays'] as int? ?? 0,
      totalLecturesPerSubject: lecturesData.map(
        (key, value) => MapEntry(key, value as int),
      ),
      isLocked: map['isLocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalWorkingDays': totalWorkingDays,
      'totalLecturesPerSubject': totalLecturesPerSubject,
      'isLocked': isLocked,
    };
  }

  /// Calculate total working days (Mon–Fri) between start and end
  static int calculateWorkingDays(DateTime start, DateTime end) {
    int count = 0;
    DateTime current = start;
    while (!current.isAfter(end)) {
      // 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat, 7=Sun
      if (current.weekday <= 5) count++;
      current = current.add(const Duration(days: 1));
    }
    return count;
  }

  /// Calculate total expected lectures per subject in semester
  static Map<String, int> calculateTotalLectures(
    DateTime start,
    DateTime end,
    Map<String, List<String>> timetableSchedule,
  ) {
    final Map<String, int> totals = {};
    DateTime current = start;

    while (!current.isAfter(end)) {
      if (current.weekday <= 5) {
        final dayName = _getDayName(current.weekday);
        final subjects = timetableSchedule[dayName] ?? [];
        for (final subject in subjects) {
          totals[subject] = (totals[subject] ?? 0) + 1;
        }
      }
      current = current.add(const Duration(days: 1));
    }

    return totals;
  }

  static String _getDayName(int weekday) {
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

  int get durationInDays => endDate.difference(startDate).inDays;

  double get progressPercentage {
    final now = DateTime.now();
    if (now.isBefore(startDate)) return 0;
    if (now.isAfter(endDate)) return 100;
    final elapsed = now.difference(startDate).inDays;
    return (elapsed / durationInDays * 100).clamp(0, 100);
  }

  bool get isEditingLocked {
    if (!isLocked) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final semesterEndDate = DateTime(endDate.year, endDate.month, endDate.day);
    return !today.isAfter(semesterEndDate);
  }
}
