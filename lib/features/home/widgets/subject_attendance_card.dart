import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/attendance_model.dart';

class SubjectAttendanceCard extends StatelessWidget {
  final SubjectAttendanceSummary summary;
  final int colorIndex;

  const SubjectAttendanceCard({
    super.key,
    required this.summary,
    required this.colorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getSubjectColor(colorIndex);
    final attendanceColor = AppTheme.getAttendanceColor(summary.percentage);
    final hasProjection = summary.remainingLectures > 0 ||
        summary.requiredToReach75 > 0 ||
        summary.extraLecturesNeeded > 0;
    final isPositiveState =
        hasProjection ? summary.requiredToReach75 == 0 : summary.isSafe;
    final statusColor =
        isPositiveState ? AppTheme.successColor : AppTheme.errorColor;
    final statusIcon = isPositiveState
        ? Icons.check_circle_outline_rounded
        : Icons.error_outline_rounded;
    final statusMessage = hasProjection
        ? (summary.requiredToReach75 == 0
            ? 'On track: can miss ${summary.canMiss} of ${summary.remainingLectures} remaining lecture${summary.remainingLectures != 1 ? 's' : ''}'
            : summary.canReach75ThisMonth
                ? 'Need to attend ${summary.requiredToReach75} of ${summary.remainingLectures} remaining lecture${summary.remainingLectures != 1 ? 's' : ''} to hit 75%'
                : 'Not enough lectures left this month. Need ${summary.extraLecturesNeeded} extra lecture${summary.extraLecturesNeeded != 1 ? 's' : ''} beyond this month to reach 75%')
        : (summary.isSafe
            ? 'Can miss ${summary.canMiss} more lecture${summary.canMiss != 1 ? 's' : ''} and stay above 75%'
            : 'Must attend ${summary.mustAttend} lecture${summary.mustAttend != 1 ? 's' : ''} to reach 75%');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Colored top bar
            Container(
              height: 4,
              color: color,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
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
                            summary.subject.substring(0, 1).toUpperCase(),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.subject,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${summary.attendedLectures}/${summary.totalLectures} attended till today',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: attendanceColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: attendanceColor.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '${summary.percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: attendanceColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: summary.totalLectures > 0
                          ? summary.attendedLectures / summary.totalLectures
                          : 0,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Can miss / Must attend indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    // Uses monthly projection when available, otherwise falls back
                    // to generic semester-to-date guidance.
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: statusColor.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          statusIcon,
                          size: 18,
                          color: statusColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            statusMessage,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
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
