import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/attendance_model.dart';
import '../models/timetable_model.dart';
import '../models/semester_model.dart';
import '../../core/constants/app_constants.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService(FirebaseFirestore.instance);
});

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService(this._db);

  // ─── TIMETABLE ───────────────────────────────────────────────────────────

  Future<void> saveTimetable(TimetableModel timetable) async {
    await _db
        .collection(AppConstants.usersCollection)
        .doc(timetable.userId)
        .collection(AppConstants.timetableCollection)
        .doc('current')
        .set(timetable.toMap());
  }

  Future<TimetableModel?> getTimetable(String userId) async {
    final doc = await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.timetableCollection)
        .doc('current')
        .get();

    if (!doc.exists) return null;
    return TimetableModel.fromFirestore(doc);
  }

  Stream<TimetableModel?> watchTimetable(String userId) {
    return _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.timetableCollection)
        .doc('current')
        .snapshots()
        .map((doc) {
          if (!doc.exists) return null;
          return TimetableModel.fromFirestore(doc);
        });
  }

  // ─── SEMESTER ────────────────────────────────────────────────────────────

  Future<void> saveSemester(SemesterModel semester) async {
    await _db
        .collection(AppConstants.usersCollection)
        .doc(semester.userId)
        .collection(AppConstants.semesterCollection)
        .doc('current')
        .set(semester.toMap());
  }

  Future<SemesterModel?> getSemester(String userId) async {
    final doc = await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.semesterCollection)
        .doc('current')
        .get();

    if (!doc.exists) return null;
    return SemesterModel.fromFirestore(doc);
  }

  Stream<SemesterModel?> watchSemester(String userId) {
    return _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.semesterCollection)
        .doc('current')
        .snapshots()
        .map((doc) {
          if (!doc.exists) return null;
          return SemesterModel.fromFirestore(doc);
        });
  }

  // ─── ATTENDANCE ──────────────────────────────────────────────────────────

  Future<void> markAttendance(AttendanceRecord record) async {
    final docId = '${record.userId}_${_dateKey(record.date)}_${record.subject}';
    await _db
        .collection(AppConstants.usersCollection)
        .doc(record.userId)
        .collection(AppConstants.attendanceCollection)
        .doc(docId)
        .set(record.toMap());
  }

  Future<void> markBulkAttendance(List<AttendanceRecord> records) async {
    final batch = _db.batch();
    for (final record in records) {
      final docId =
          '${record.userId}_${_dateKey(record.date)}_${record.subject}';
      final ref = _db
          .collection(AppConstants.usersCollection)
          .doc(record.userId)
          .collection(AppConstants.attendanceCollection)
          .doc(docId);
      batch.set(ref, record.toMap());
    }
    await batch.commit();
  }

  Future<List<AttendanceRecord>> getAttendanceForDate(
    String userId,
    DateTime date,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.attendanceCollection)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThan: Timestamp.fromDate(endOfDay))
        .get();

    return snapshot.docs
        .map((doc) => AttendanceRecord.fromFirestore(doc))
        .toList();
  }

  Stream<List<AttendanceRecord>> watchAllAttendance(String userId) {
    return _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.attendanceCollection)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AttendanceRecord.fromFirestore(doc))
              .toList(),
        );
  }

  Future<List<AttendanceRecord>> getAllAttendance(String userId) async {
    final snapshot = await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.attendanceCollection)
        .orderBy('date', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => AttendanceRecord.fromFirestore(doc))
        .toList();
  }

  Future<void> deleteAllAttendance(String userId) async {
    final snapshot = await _db
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.attendanceCollection)
        .get();

    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
