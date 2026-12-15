import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';

class TodaysWorkoutCard extends StatelessWidget {
  final TodayWorkoutPlan plan;
  final VoidCallback onResumeWorkout;
  final ValueChanged<RoutineEntity> onStartRoutine;
  final VoidCallback onQuickStartEmpty;

  const TodaysWorkoutCard({
    super.key,
    required this.plan,
    required this.onResumeWorkout,
    required this.onStartRoutine,
    required this.onQuickStartEmpty,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: plan.hasActiveSession
              ? AppColors.secondary.withValues(alpha: 0.55)
              : context.app.border.withValues(alpha: isDark ? 0.7 : 0.85),
          width: plan.hasActiveSession ? 1.2 : 0.8,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: _buildBody(context, theme),
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme) {
    // 1. Active unfinished workout -> Resume Workout
    if (plan.hasActiveSession) {
      final session = plan.activeSession!;
      final exCount = session.exerciseList.where((e) => !e.isSkipped).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusBadge(
            label: 'WORKOUT IN PROGRESS',
            color: AppColors.secondary,
          ),
          SizedBox(height: 10.h),
          Text(
            session.routineName,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            '$exCount ${exCount == 1 ? 'exercise' : 'exercises'} · Tap to continue where you left off',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
            ),
          ),
          SizedBox(height: 16.h),
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.mediumImpact();
                onResumeWorkout();
              },
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedPlay,
                size: 18.sp,
                color: Colors.white,
              ),
              label: const Text(
                'Resume Workout',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // 2. Completed workout today
    if (plan.isCompletedToday) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusBadge(label: 'COMPLETED TODAY', color: AppColors.success),
          SizedBox(height: 10.h),
          Text(
            plan.completedTodayRoutineName!,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'Great session! Rest up or start another workout anytime.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
            ),
          ),
          SizedBox(height: 14.h),
          SizedBox(
            width: double.infinity,
            height: 42.h,
            child: OutlinedButton.icon(
              onPressed: () {
                HapticFeedback.selectionClick();
                onQuickStartEmpty();
              },
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedAdd01,
                size: 16.sp,
                color: context.colors.primary,
              ),
              label: Text(
                'Quick Start Another Workout',
                style: TextStyle(
                  color: context.colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: context.colors.primary.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // 3. Next scheduled routine
    if (plan.hasNextRoutine) {
      final routine = plan.nextRoutine!;
      final exCount = routine.workoutList?.length ?? 0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusBadge(
            label: "TODAY'S WORKOUT",
            color: context.colors.primary,
          ),
          SizedBox(height: 10.h),
          Text(
            routine.routineName,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            '$exCount ${exCount == 1 ? 'exercise' : 'exercises'} · Approximately ${plan.estimatedMinutes} minutes',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
            ),
          ),
          SizedBox(height: 16.h),
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.mediumImpact();
                onStartRoutine(routine);
              },
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedPlay,
                size: 18.sp,
                color: Colors.white,
              ),
              label: const Text(
                'Start Workout',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // 4. Empty state (no routines created yet)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatusBadge(
          label: 'QUICK START',
          color: context.colors.primary,
        ),
        SizedBox(height: 10.h),
        Text(
          'Ready to train?',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          'Start a workout and track your progress.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          width: double.infinity,
          height: 46.h,
          child: ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              onQuickStartEmpty();
            },
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedAdd01,
              size: 18.sp,
              color: Colors.white,
            ),
            label: const Text(
              'Quick Start Empty Workout',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
