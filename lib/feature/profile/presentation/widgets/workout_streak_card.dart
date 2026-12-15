import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';

enum StreakFilter { currentMonth, last3Months, fullYear }

class WorkoutStreakCard extends StatefulWidget {
  const WorkoutStreakCard({super.key});

  @override
  State<WorkoutStreakCard> createState() => _WorkoutStreakCardState();
}

class _WorkoutStreakCardState extends State<WorkoutStreakCard> {
  StreakFilter _filter = StreakFilter.currentMonth;
  Set<DateTime> _workoutDays = {};
  int _currentStreak = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadWorkoutDays();
  }

  DateTime _normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _loadWorkoutDays() async {
    try {
      final db = await DBHelper().database;
      final userId = await SessionManager.getUserId();

      final rows = userId != null
          ? await db.query(
              'tb_workout_session',
              columns: ['ws_start_time', 'timestamp'],
              where: 'ws_user_id = ? AND ws_status = 1 AND deleted_at IS NULL',
              whereArgs: [userId],
            )
          : await db.query(
              'tb_workout_session',
              columns: ['ws_start_time', 'timestamp'],
              where: 'ws_status = 1 AND deleted_at IS NULL',
            );

      final days = <DateTime>{};
      for (final row in rows) {
        final raw = (row['ws_start_time'] ?? row['timestamp'])?.toString();
        if (raw == null || raw.isEmpty) continue;
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) {
          days.add(_normalize(parsed));
        }
      }

      var streak = 0;
      var cursor = _normalize(DateTime.now());
      if (!days.contains(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      }
      while (days.contains(cursor)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }

      if (!mounted) return;
      setState(() {
        _workoutDays = days;
        _currentStreak = streak;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<DateTime> _monthsToDisplay() {
    final now = DateTime.now();
    return switch (_filter) {
      StreakFilter.currentMonth => [DateTime(now.year, now.month)],
      StreakFilter.last3Months => List.generate(
        3,
        (i) => DateTime(now.year, now.month - i),
      ),
      StreakFilter.fullYear => List.generate(
        12,
        (i) => DateTime(now.year, now.month - i),
      ),
    };
  }

  String _filterLabel(StreakFilter filter) => switch (filter) {
    StreakFilter.currentMonth => 'This Month',
    StreakFilter.last3Months => 'Last 3 Months',
    StreakFilter.fullYear => 'Full Year',
  };

  void _openFilterSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF0B0B0B) : Colors.white;
    final fg = isDark ? Colors.white : Colors.black;

    showModalBottomSheet(
      context: context,
      backgroundColor: sheetBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg.r),
        ),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Workout Streak Range',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              SizedBox(height: 12.h),
              ...StreakFilter.values.map((f) {
                final selected = _filter == f;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _filterLabel(f),
                    style: TextStyle(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  trailing: selected
                      ? HugeIcon(
                          icon: HugeIcons.strokeRoundedTick02,
                          size: 20.sp,
                          color: fg,
                        )
                      : null,
                  onTap: () {
                    setState(() => _filter = f);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? Colors.black : Colors.white;
    final activeDot = isDark ? Colors.white : Colors.black;
    final inactiveDot = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.12);
    final fg = isDark ? Colors.white : Colors.black;
    final mutedFg = isDark
        ? Colors.white.withValues(alpha: 0.65)
        : Colors.black.withValues(alpha: 0.60);

    final months = _monthsToDisplay();
    final now = DateTime.now();
    final currentMonthCount = _workoutDays
        .where((d) => d.year == now.year && d.month == now.month)
        .length;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Month / Streak on left + Filter / View More on right
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _filter == StreakFilter.currentMonth
                        ? DateFormat('MMMM').format(now)
                        : _filterLabel(_filter),
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '$_currentStreak day streak · $currentMonthCount this month',
                    style: TextStyle(fontSize: 12.sp, color: mutedFg),
                  ),
                ],
              ),
              InkWell(
                onTap: _openFilterSheet,
                borderRadius: BorderRadius.circular(20.r),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: inactiveDot,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedFilterHorizontal,
                        size: 14.sp,
                        color: fg,
                      ),
                      SizedBox(width: 5.w),
                      Text(
                        _filter == StreakFilter.currentMonth
                            ? 'View more'
                            : _filterLabel(_filter),
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 16.h),

          if (_loading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: Center(
                child: SizedBox(
                  width: 20.w,
                  height: 20.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: activeDot,
                  ),
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: months.map((monthDate) {
                final daysInMonth = DateUtils.getDaysInMonth(
                  monthDate.year,
                  monthDate.month,
                );
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: monthDate == months.last ? 0 : 14.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_filter != StreakFilter.currentMonth) ...[
                        Text(
                          DateFormat('MMMM yyyy').format(monthDate),
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: mutedFg,
                          ),
                        ),
                        SizedBox(height: 8.h),
                      ],
                      _MonthDotMatrix(
                        year: monthDate.year,
                        month: monthDate.month,
                        daysInMonth: daysInMonth,
                        workoutDays: _workoutDays,
                        activeColor: activeDot,
                        inactiveColor: inactiveDot,
                        isDark: isDark,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _MonthDotMatrix extends StatelessWidget {
  final int year;
  final int month;
  final int daysInMonth;
  final Set<DateTime> workoutDays;
  final Color activeColor;
  final Color inactiveColor;
  final bool isDark;

  const _MonthDotMatrix({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.workoutDays,
    required this.activeColor,
    required this.inactiveColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // 8 columns x 4 rows (or more if 31 days -> 8x4 = 32 slots), matching the sleek horizontal dot matrix
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: daysInMonth,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 8,
        mainAxisSpacing: 8.h,
        crossAxisSpacing: 8.w,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        final day = index + 1;
        final date = DateTime(year, month, day);
        final hasWorkout = workoutDays.contains(date);

        return Tooltip(
          message:
              '${DateFormat('MMM d').format(date)}: ${hasWorkout ? "Workout logged" : "Rest day"}',
          child: Center(
            child: Container(
              width: 11.w,
              height: 11.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasWorkout ? activeColor : inactiveColor,
                boxShadow: hasWorkout && isDark
                    ? [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.45),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        );
      },
    );
  }
}
