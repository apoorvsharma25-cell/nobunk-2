import 'package:cloud_firestore/cloud_firestore.dart';

class TimetableModel {
  final String userId;
  final Map<String, List<String>> schedule; // Day -> List of subjects

  TimetableModel({required this.userId, required this.schedule});

  factory TimetableModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final scheduleData = data['schedule'] as Map<String, dynamic>? ?? {};
    return TimetableModel(
      userId: data['userId'] as String? ?? '',
      schedule: scheduleData.map(
        (key, value) => MapEntry(key, List<String>.from(value as List)),
      ),
    );
  }

  factory TimetableModel.fromMap(Map<String, dynamic> map) {
    final scheduleData = map['schedule'] as Map<String, dynamic>? ?? {};
    return TimetableModel(
      userId: map['userId'] as String? ?? '',
      schedule: scheduleData.map(
        (key, value) => MapEntry(key, List<String>.from(value as List)),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {'userId': userId, 'schedule': schedule};
  }

  List<String> get allSubjects {
    final subjects = <String>{};
    for (final daySubjects in schedule.values) {
      subjects.addAll(daySubjects);
    }
    return subjects.toList()..sort();
  }

  List<String> getSubjectsForDay(String day) {
    return schedule[day] ?? [];
  }

  TimetableModel copyWith({
    String? userId,
    Map<String, List<String>>? schedule,
  }) {
    return TimetableModel(
      userId: userId ?? this.userId,
      schedule: schedule ?? this.schedule,
    );
  }
}
