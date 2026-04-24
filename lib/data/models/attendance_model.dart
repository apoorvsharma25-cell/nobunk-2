import 'package:cloud_firestore/cloud_firestore.dart';

enum AttendanceStatus { present, absent }

class AttendanceRecord {
  final String id;
  final DateTime date;
  final String subject;
  final AttendanceStatus status;
  final String userId;

  AttendanceRecord({
    required this.id,
    required this.date,
    required this.subject,
    required this.status,
    required this.userId,
  });

  factory AttendanceRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AttendanceRecord(
      id: doc.id,
      date: (data['date'] as Timestamp).toDate(),
      subject: data['subject'] as String,
      status: data['status'] == 'present'
          ? AttendanceStatus.present
          : AttendanceStatus.absent,
      userId: data['userId'] as String,
    );
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'] as String? ?? '',
      date: map['date'] is Timestamp
          ? (map['date'] as Timestamp).toDate()
          : DateTime.parse(map['date'] as String),
      subject: map['subject'] as String,
      status: map['status'] == 'present'
          ? AttendanceStatus.present
          : AttendanceStatus.absent,
      userId: map['userId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'subject': subject,
      'status': status == AttendanceStatus.present ? 'present' : 'absent',
      'userId': userId,
    };
  }

  AttendanceRecord copyWith({
    String? id,
    DateTime? date,
    String? subject,
    AttendanceStatus? status,
    String? userId,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      date: date ?? this.date,
      subject: subject ?? this.subject,
      status: status ?? this.status,
      userId: userId ?? this.userId,
    );
  }
}

class SubjectAttendanceSummary {
  final String subject;
  final int totalLectures;
  final int attendedLectures;
  final double percentage;
  final int canMiss; // lectures can still miss
  final int mustAttend; // lectures must attend to reach 75%
  final bool isSafe; // >= 75%
  final int remainingLectures;
  final int requiredToReach75;
  final bool canReach75ThisMonth;
  final int extraLecturesNeeded;

  SubjectAttendanceSummary({
    required this.subject,
    required this.totalLectures,
    required this.attendedLectures,
    required this.percentage,
    required this.canMiss,
    required this.mustAttend,
    required this.isSafe,
    this.remainingLectures = 0,
    this.requiredToReach75 = 0,
    this.canReach75ThisMonth = true,
    this.extraLecturesNeeded = 0,
  });

  factory SubjectAttendanceSummary.calculate({
    required String subject,
    required int totalLectures,
    required int attendedLectures,
  }) {
    final double percentage =
        totalLectures > 0 ? (attendedLectures / totalLectures) * 100 : 0;

    final bool isSafe = percentage >= 75;
    int canMiss = 0;
    int mustAttend = 0;

    if (isSafe) {
      // How many can I miss while staying >= 75%?
      // (attended) / (total + x) >= 0.75
      // attended >= 0.75 * (total + x)
      // attended / 0.75 >= total + x
      // x <= attended/0.75 - total
      canMiss = ((attendedLectures / 0.75) - totalLectures).floor();
      if (canMiss < 0) canMiss = 0;
    } else {
      // How many must I attend to reach >= 75%?
      // (attended + x) / (total + x) >= 0.75
      // attended + x >= 0.75 * total + 0.75x
      // attended - 0.75*total >= 0.75x - x
      // attended - 0.75*total >= -0.25x
      // x >= (0.75*total - attended) / 0.25
      final double required = (0.75 * totalLectures - attendedLectures) / 0.25;
      mustAttend = required.ceil();
      if (mustAttend < 0) mustAttend = 0;
    }

    return SubjectAttendanceSummary(
      subject: subject,
      totalLectures: totalLectures,
      attendedLectures: attendedLectures,
      percentage: percentage,
      canMiss: canMiss,
      mustAttend: mustAttend,
      isSafe: isSafe,
    );
  }

  factory SubjectAttendanceSummary.calculateMonthlyProjection({
    required String subject,
    required int attendedLectures,
    required int conductedLectures,
    required int plannedLecturesThisMonth,
  }) {
    final safeConducted = conductedLectures < 0 ? 0 : conductedLectures;
    final safePlanned =
        plannedLecturesThisMonth < 0 ? 0 : plannedLecturesThisMonth;
    final safeAttended = attendedLectures < 0 ? 0 : attendedLectures;

    final percentage =
        safeConducted > 0 ? (safeAttended / safeConducted) * 100 : 0.0;

    final remainingLectures = (safePlanned - safeConducted).clamp(0, 1 << 30);
    final requiredToReach75 =
        ((0.75 * safePlanned) - safeAttended).ceil().clamp(0, 1 << 30);
    final canReach75ThisMonth = requiredToReach75 <= remainingLectures;
    final extraLecturesNeeded =
        canReach75ThisMonth ? 0 : requiredToReach75 - remainingLectures;
    final canMiss = canReach75ThisMonth
        ? (remainingLectures - requiredToReach75).clamp(0, 1 << 30)
        : 0;

    return SubjectAttendanceSummary(
      subject: subject,
      totalLectures: safeConducted,
      attendedLectures: safeAttended,
      percentage: percentage,
      canMiss: canMiss,
      mustAttend: requiredToReach75,
      isSafe: requiredToReach75 == 0,
      remainingLectures: remainingLectures,
      requiredToReach75: requiredToReach75,
      canReach75ThisMonth: canReach75ThisMonth,
      extraLecturesNeeded: extraLecturesNeeded,
    );
  }
}
