class AppConstants {
  static const double minAttendancePercentage = 75.0;

  static const List<String> weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  // Firestore collection names
  static const String usersCollection = 'users';
  static const String timetableCollection = 'timetable';
  static const String semesterCollection = 'semester';
  static const String attendanceCollection = 'attendance';
}
