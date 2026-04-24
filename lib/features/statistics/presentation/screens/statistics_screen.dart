import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:animate_do/animate_do.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../attendance/providers/attendance_provider.dart';
import '../../../../data/models/attendance_model.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: colors.primary,
          labelColor: colors.onSurface,
          unselectedLabelColor: colors.onSurface.withOpacity(0.6),
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart_rounded), text: 'Bar'),
            Tab(icon: Icon(Icons.show_chart_rounded), text: 'Trend'),
            Tab(icon: Icon(Icons.pie_chart_rounded), text: 'Pie'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _BarChartTab(),
          _LineChartTab(),
          _PieChartTab(),
        ],
      ),
    );
  }
}

// ─── Bar Chart Tab ────────────────────────────────────────────────────────────

class _BarChartTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final summaries = ref.watch(semesterToDateSubjectSummariesProvider);

    if (summaries.isEmpty) {
      return const _EmptyChart(message: 'No attendance data yet');
    }

    final subjects = summaries.keys.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ChartHeader(
            title: 'Subject-wise Attendance',
            subtitle: 'Attendance percentage per subject',
          ),
          const SizedBox(height: 24),
          FadeInUp(
            child: Container(
              height: 300,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  minY: 0,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) => AppTheme.primaryColor,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${subjects[groupIndex]} ${rod.toY.toStringAsFixed(1)}%',
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= subjects.length) {
                            return const SizedBox();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              subjects[idx].length > 4
                                  ? subjects[idx].substring(0, 4)
                                  : subjects[idx],
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurface.withOpacity(0.72),
                              ),
                            ),
                          );
                        },
                        reservedSize: 28,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 25,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurface.withOpacity(0.72),
                            ),
                          );
                        },
                        reservedSize: 36,
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: colors.onSurface.withOpacity(0.12),
                      strokeWidth: 1,
                      dashArray: value == 75 ? null : [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: subjects.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final subject = entry.value;
                    final summary = summaries[subject]!;
                    final color = AppTheme.getSubjectColor(idx);

                    return BarChartGroupData(
                      x: idx,
                      barRods: [
                        BarChartRodData(
                          toY: summary.percentage,
                          color: color,
                          width: 24,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(6),
                            topRight: Radius.circular(6),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: 100,
                            color: color.withOpacity(0.1),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // 75% threshold line note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.warningColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: AppTheme.warningColor.withOpacity(0.35)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline,
                    color: AppTheme.warningColor, size: 18),
                SizedBox(width: 8),
                Text(
                  'Minimum required attendance: 75%',
                  style: TextStyle(
                    color: AppTheme.warningColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Subject legend
          ...subjects.asMap().entries.map((entry) {
            final summary = summaries[entry.value]!;
            return _SubjectLegendRow(
              summary: summary,
              colorIndex: entry.key,
            );
          }),
        ],
      ),
    );
  }
}

// ─── Line Chart Tab ───────────────────────────────────────────────────────────

class _LineChartTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semesterMonths = ref.watch(semesterMonthsProvider);
    final trendSeries = ref.watch(subjectMonthlyTrendProvider);

    if (semesterMonths.isEmpty) {
      return const _EmptyChart(
        message: 'Set semester dates to view month-wise trends',
      );
    }

    if (trendSeries.isEmpty) {
      return const _EmptyChart(message: 'No subject data available yet');
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ChartHeader(
            title: 'Subject Trends By Month',
            subtitle:
                'Each subject shown separately with monthly % and attended/conducted counts',
          ),
          const SizedBox(height: 24),
          ...trendSeries.asMap().entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FadeInUp(
                delay: Duration(milliseconds: 60 * entry.key),
                child: _SubjectMonthlyTrendCard(
                  series: entry.value,
                  months: semesterMonths,
                  colorIndex: entry.key,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SubjectMonthlyTrendCard extends StatelessWidget {
  final SubjectMonthlyTrendSeries series;
  final List<DateTime> months;
  final int colorIndex;

  const _SubjectMonthlyTrendCard({
    required this.series,
    required this.months,
    required this.colorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = AppTheme.getSubjectColor(colorIndex);
    final monthLabel = DateFormat('MMM yy');
    final compactMonthLabel = DateFormat('MMM');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  series.subject,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 100,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (touchedSpot) => AppTheme.primaryColor,
                    getTooltipItems: (spots) {
                      return spots.map((spot) {
                        final monthIndex = spot.x.toInt();
                        if (monthIndex < 0 || monthIndex >= months.length) {
                          return null;
                        }
                        final point = series.points[monthIndex];
                        final month = months[monthIndex];
                        return LineTooltipItem(
                          '${monthLabel.format(month)}\n${spot.y.toStringAsFixed(1)}%\nAttended: ${point.attendedLectures}\nConducted: ${point.totalLectures}',
                          TextStyle(
                            color: colors.onPrimary,
                            fontSize: 11,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 25,
                      reservedSize: 34,
                      getTitlesWidget: (value, meta) => Text(
                        '${value.toInt()}%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: months.length > 8 ? 2 : 1,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= months.length) {
                          return const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            DateFormat('MMM').format(months[idx]),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurface.withOpacity(0.7),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: value == 75
                        ? AppTheme.warningColor.withOpacity(0.5)
                        : colors.onSurface.withOpacity(0.12),
                    strokeWidth: value == 75 ? 2 : 1,
                    dashArray: value == 75 ? [6, 4] : [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: series.points.asMap().entries.map((entry) {
                      return FlSpot(
                          entry.key.toDouble(), entry.value.percentage);
                    }).toList(),
                    isCurved: false,
                    color: color,
                    barWidth: 2.6,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: color,
                          strokeColor: colors.surface,
                          strokeWidth: 1.5,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(show: false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: series.points.map((point) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.surface.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.outline.withOpacity(0.7)),
                ),
                child: Text(
                  '${compactMonthLabel.format(point.month)} ${point.percentage.toStringAsFixed(0)}% (${point.attendedLectures}/${point.totalLectures})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurface.withOpacity(0.85),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─── Pie Chart Tab ────────────────────────────────────────────────────────────

class _PieChartTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pieData = ref.watch(semesterToDatePieDataProvider);

    if (pieData.totalLectures == 0) {
      return const _EmptyChart(message: 'No attendance data yet');
    }

    final totalConducted = pieData.totalLectures;
    final present = pieData.presentLectures;
    final absent = pieData.absentLectures;
    final unmarked = pieData.unmarkedLectures;

    final presentPct = totalConducted > 0 ? present / totalConducted * 100 : 0;
    final absentPct = totalConducted > 0 ? absent / totalConducted * 100 : 0;
    final unmarkedPct =
        totalConducted > 0 ? unmarked / totalConducted * 100 : 0;

    final summaries = ref.watch(semesterToDateSubjectSummariesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const _ChartHeader(
            title: 'Present vs Absent',
            subtitle:
                'Total conducted lectures as baseline; updates as attendance is marked',
          ),
          const SizedBox(height: 24),
          FadeInUp(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 250,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 4,
                        centerSpaceRadius: 60,
                        sections: [
                          PieChartSectionData(
                            value: present.toDouble(),
                            title: '${presentPct.toStringAsFixed(1)}%',
                            color: AppTheme.successColor,
                            radius: 80,
                            titleStyle: TextStyle(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PieChartSectionData(
                            value: absent.toDouble(),
                            title: '${absentPct.toStringAsFixed(1)}%',
                            color: AppTheme.errorColor,
                            radius: 80,
                            titleStyle: TextStyle(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PieChartSectionData(
                            value: unmarked.toDouble(),
                            title: '${unmarkedPct.toStringAsFixed(1)}%',
                            color: colors.onSurface.withOpacity(0.4),
                            radius: 80,
                            titleStyle: TextStyle(
                              color: colors.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 20,
                    runSpacing: 10,
                    children: [
                      _PieLegend(
                        color: AppTheme.successColor,
                        label: 'Present',
                        count: present,
                      ),
                      _PieLegend(
                        color: AppTheme.errorColor,
                        label: 'Absent',
                        count: absent,
                      ),
                      _PieLegend(
                        color: Colors.blueGrey,
                        label: 'Unmarked',
                        count: unmarked,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _ChartHeader(
            title: 'Subject Breakdown',
            subtitle: 'Semester-to-date present/conducted per subject',
          ),
          const SizedBox(height: 16),
          ...summaries.entries.toList().asMap().entries.map((entry) {
            return _SubjectPieRow(
              summary: entry.value.value,
              colorIndex: entry.key,
            );
          }),
        ],
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _ChartHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ChartHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurface.withOpacity(0.65),
          ),
        ),
      ],
    );
  }
}

class _EmptyChart extends StatelessWidget {
  final String message;

  const _EmptyChart({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bar_chart_rounded,
            size: 80,
            color: colors.primary,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
          ),
        ],
      ),
    );
  }
}

class _PieLegend extends StatelessWidget {
  final Color color;
  final String label;
  final int count;

  const _PieLegend({
    required this.color,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          '$label ($count)',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
        ),
      ],
    );
  }
}

class _SubjectLegendRow extends StatelessWidget {
  final SubjectAttendanceSummary summary;
  final int colorIndex;

  const _SubjectLegendRow({
    required this.summary,
    required this.colorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = AppTheme.getSubjectColor(colorIndex);
    final attendColor = AppTheme.getAttendanceColor(summary.percentage);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              summary.subject,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
          Text(
            '${summary.attendedLectures}/${summary.totalLectures}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurface.withOpacity(0.65),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${summary.percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              color: attendColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectPieRow extends StatelessWidget {
  final SubjectAttendanceSummary summary;
  final int colorIndex;

  const _SubjectPieRow({
    required this.summary,
    required this.colorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = AppTheme.getSubjectColor(colorIndex);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                summary.subject,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ),
            SizedBox(
              width: 140,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: summary.totalLectures > 0
                      ? summary.attendedLectures / summary.totalLectures
                      : 0,
                  backgroundColor: colors.onSurface.withOpacity(0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.successColor,
                  ),
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${summary.percentage.toStringAsFixed(0)}%',
              style: TextStyle(
                color: AppTheme.getAttendanceColor(summary.percentage),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
