import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';

class RecentWorkoutsSection extends StatelessWidget {
  final List<RecentWorkoutItem> workouts;
  final String weightUnit;
  final void Function(int workoutSessionId) onTapWorkout;
  final VoidCallback onTapViewAll;

  const RecentWorkoutsSection({
    super.key,
    required this.workouts,
    required this.weightUnit,
    required this.onTapWorkout,
    required this.onTapViewAll,
  });

  String _formatDateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('MMM d').format(dt);
  }

  String _formatDuration(int ms) {
    final mins = Duration(milliseconds: ms).inMinutes;
    if (mins < 60) return '${mins}m';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m > 0 ? '${h}h ${m}m' : '${h}h';
  }

  @override
  Widget build(BuildContext context) {
    if (workouts.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Workouts',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onTapViewAll();
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'View All',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: context.app.card,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: context.app.border),
          ),
          child: Column(
            children: [
              for (int i = 0; i < workouts.length; i++) ...[
                _RecentWorkoutRow(
                  item: workouts[i],
                  dateLabel: _formatDateLabel(workouts[i].startTime),
                  durationLabel: _formatDuration(workouts[i].durationMs),
                  weightUnit: weightUnit,
                  onTap: () => onTapWorkout(workouts[i].workoutSessionId),
                ),
                if (i < workouts.length - 1)
                  Divider(
                    height: 1,
                    indent: 16.w,
                    endIndent: 16.w,
                    color: context.app.border,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentWorkoutRow extends StatefulWidget {
  final RecentWorkoutItem item;
  final String dateLabel;
  final String durationLabel;
  final String weightUnit;
  final VoidCallback onTap;

  const _RecentWorkoutRow({
    required this.item,
    required this.dateLabel,
    required this.durationLabel,
    required this.weightUnit,
    required this.onTap,
  });

  @override
  State<_RecentWorkoutRow> createState() => _RecentWorkoutRowState();
}

class _RecentWorkoutRowState extends State<_RecentWorkoutRow> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;

    final metaParts = <String>[
      widget.dateLabel,
      widget.durationLabel,
      '${item.exerciseCount} exercises',
    ];
    if (item.volumeKg > 0) {
      metaParts.add(
        WeightConverter.formatWeight(
          item.volumeKg,
          unit: widget.weightUnit,
          decimals: 0,
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOutCubic,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 13.h),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.routineName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (item.prExerciseName != null) ...[
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              'PR · ${item.prExerciseName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.sp,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                size: 16.sp,
                color: context.app.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
