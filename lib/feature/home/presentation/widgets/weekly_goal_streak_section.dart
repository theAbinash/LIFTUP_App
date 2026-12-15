import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/home/domain/services/home_analytics_calculator.dart';

class WeeklyGoalStreakSection extends StatelessWidget {
  final WeeklyStatsSummary stats;
  final void Function(int weeklyGoal, int weekStartDay) onUpdateSettings;

  const WeeklyGoalStreakSection({
    super.key,
    required this.stats,
    required this.onUpdateSettings,
  });

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m';
    return '0m';
  }

  void _openGoalConfigSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    int goal = stats.weeklyGoal;
    int startDay = stats.weekStartDay;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) => ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: sheetCtx.app.card.withValues(
                    alpha: isDark ? 0.92 : 0.96,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24.r),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 20.h),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 36.w,
                            height: 4.h,
                            decoration: BoxDecoration(
                              color: sheetCtx.app.border,
                              borderRadius: BorderRadius.circular(2.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'Weekly Goal',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Target workouts per week',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: sheetCtx.app.textSecondary,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Wrap(
                          spacing: 8.w,
                          children: List.generate(7, (idx) {
                            final val = idx + 1;
                            final selected = goal == val;
                            return ChoiceChip(
                              label: Text('$val'),
                              selected: selected,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setModalState(() => goal = val);
                              },
                            );
                          }),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'First Day of Week',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: sheetCtx.app.textSecondary,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(value: 1, label: Text('Monday')),
                            ButtonSegment(value: 7, label: Text('Sunday')),
                          ],
                          selected: {startDay == 7 ? 7 : 1},
                          onSelectionChanged: (s) {
                            HapticFeedback.selectionClick();
                            setModalState(() => startDay = s.first);
                          },
                        ),
                        SizedBox(height: 18.h),
                        SizedBox(
                          width: double.infinity,
                          height: 44.h,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              onUpdateSettings(goal, startDay);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: sheetCtx.colors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: const Text(
                              'Save Goal',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final progress = stats.weeklyGoal > 0
        ? (stats.completedThisWeek / stats.weeklyGoal).clamp(0.0, 1.0)
        : 0.0;
    final goalMet = stats.completedThisWeek >= stats.weeklyGoal;
    final volFormatted = NumberFormat('#,##0').format(
      stats.totalVolumeKgThisWeek.round(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 2. Weekly Goal & Streak
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: context.app.card,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: context.app.border.withValues(alpha: isDark ? 0.7 : 0.85),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              // Circular Progress Ring
              SizedBox(
                width: 62.w,
                height: 62.w,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 62.w,
                      height: 62.w,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 6.w,
                        strokeCap: StrokeCap.round,
                        backgroundColor: context.app.border.withValues(
                          alpha: 0.45,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          goalMet ? AppColors.success : context.colors.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${stats.completedThisWeek}/${stats.weeklyGoal}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${stats.completedThisWeek} of ${stats.weeklyGoal} workouts this week',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 5.h),
                    Row(
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedFire,
                          size: 15.sp,
                          color: stats.weekStreak > 0
                              ? AppColors.secondary
                              : context.app.textSecondary,
                        ),
                        SizedBox(width: 5.w),
                        Text(
                          stats.weekStreak > 0
                              ? '${stats.weekStreak}-week streak'
                              : 'Start your weekly streak',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: stats.weekStreak > 0
                                ? AppColors.secondary
                                : context.app.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit Weekly Goal',
                onPressed: () => _openGoalConfigSheet(context),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedSettings01,
                  size: 18.sp,
                  color: context.app.textSecondary,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 12.h),

        // 3. This Week Activity Strip
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: context.app.card,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: context.app.border.withValues(alpha: isDark ? 0.7 : 0.85),
              width: 0.8,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: stats.days.map((day) {
                  return _DayDot(day: day);
                }).toList(),
              ),
              SizedBox(height: 12.h),
              Divider(
                height: 1,
                thickness: 0.6,
                color: context.app.border.withValues(alpha: 0.55),
              ),
              SizedBox(height: 10.h),
              Text(
                '${stats.completedThisWeek} ${stats.completedThisWeek == 1 ? 'workout' : 'workouts'} · ${_formatDuration(stats.totalDurationThisWeek)} · $volFormatted kg volume',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.app.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  final WeekDayActivity day;

  const _DayDot({required this.day});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTrained = day.status == WeekDayStatus.trained;
    final isMissed = day.status == WeekDayStatus.missed;

    Color circleBg;
    Color borderColor;
    Widget? inner;

    if (isTrained) {
      circleBg = AppColors.success;
      borderColor = AppColors.success;
      inner = HugeIcon(
        icon: HugeIcons.strokeRoundedTick02,
        size: 13.sp,
        color: Colors.white,
      );
    } else if (isMissed) {
      circleBg = AppColors.error.withValues(alpha: 0.12);
      borderColor = AppColors.error.withValues(alpha: 0.6);
      inner = HugeIcon(
        icon: HugeIcons.strokeRoundedCancel01,
        size: 12.sp,
        color: AppColors.error,
      );
    } else {
      circleBg = Colors.transparent;
      borderColor = day.isToday
          ? context.colors.primary
          : context.app.border.withValues(alpha: 0.9);
      inner = day.isToday
          ? Container(
              width: 6.w,
              height: 6.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.primary,
              ),
            )
          : null;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          day.label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 11.sp,
            fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w500,
            color: day.isToday
                ? context.colors.primary
                : context.app.textSecondary,
          ),
        ),
        SizedBox(height: 6.h),
        Container(
          width: 26.w,
          height: 26.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: circleBg,
            border: Border.all(
              color: borderColor,
              width: day.isToday && !isTrained ? 1.8 : 1.2,
            ),
          ),
          alignment: Alignment.center,
          child: inner,
        ),
      ],
    );
  }
}
