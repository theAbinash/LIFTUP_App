import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/domain/entities/training_statistics.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';
import 'package:liftup/feature/profile/presentation/pages/exercise_progress_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_history_detail_page.dart';

class TrainingAnalyticsPage extends StatefulWidget {
  const TrainingAnalyticsPage({super.key});

  @override
  State<TrainingAnalyticsPage> createState() => _TrainingAnalyticsPageState();
}

class _TrainingAnalyticsPageState extends State<TrainingAnalyticsPage> {
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      appBar: AppBar(title: const Text('Training Statistics')),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          if (state is ProfileLoading || state is ProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ProfileError) {
            return Center(child: Text(state.message));
          }
          final stats = (state as ProfileLoaded).trainingStats;
          final totals = stats.totals;
          final unit = totals.weightUnit;
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final activeDay = _selectedDate ?? today;
          final daySessions = stats.sessionsByDate[activeDay] ?? const [];

          return ListView(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
            children: [
              // 2x2 Apple-style Bento Grid for All-Time Totals
              Row(
                children: [
                  Expanded(
                    child: _BentoMetricTile(
                      label: 'Workouts',
                      value: '${totals.totalWorkouts}',
                      subtitle: '${totals.trainingDays} training days',
                      accent: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _BentoMetricTile(
                      label: 'Total Time',
                      value: '${totals.totalHours.toStringAsFixed(1)}h',
                      subtitle: '${totals.weeklyStreak}w goal streak',
                      accent: AppColors.secondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: _BentoMetricTile(
                      label: 'Total Volume',
                      value: WeightConverter.formatWeight(
                        totals.totalVolumeKg,
                        unit: unit,
                        decimals: 0,
                      ),
                      subtitle: '${totals.totalCompletedSets} completed sets',
                      accent: AppColors.success,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _BentoMetricTile(
                      label: 'Total Reps',
                      value: '${totals.totalReps}',
                      subtitle: '${totals.totalExercisesPerformed} exercises',
                      accent: AppColors.warning,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 18.h),

              // GitHub-style Training Calendar Heatmap
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: context.app.card,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: context.app.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Activity Calendar',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                context.read<ProfileCubit>().changeTrainingYear(
                                  stats.selectedYear - 1,
                                );
                                setState(() => _selectedDate = null);
                              },
                              icon: const Icon(Icons.chevron_left, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                            ),
                            Text(
                              '${stats.selectedYear}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            IconButton(
                              onPressed: stats.selectedYear < now.year
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      context
                                          .read<ProfileCubit>()
                                          .changeTrainingYear(
                                            stats.selectedYear + 1,
                                          );
                                      setState(() => _selectedDate = null);
                                    }
                                  : null,
                              icon: const Icon(Icons.chevron_right, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    if (totals.totalWorkouts == 0)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        child: Text(
                          'Complete your first workout to light up your training calendar.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.app.textSecondary,
                          ),
                        ),
                      )
                    else
                      _YearHeatmapGrid(
                        year: stats.selectedYear,
                        today: today,
                        selectedDate: activeDay,
                        dayActivities: stats.dayActivities,
                        onSelectDate: (d) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedDate = d);
                        },
                      ),
                    if (totals.totalWorkouts > 0) ...[
                      SizedBox(height: 12.h),
                      Divider(height: 1, color: context.app.border),
                      SizedBox(height: 10.h),
                      Text(
                        DateFormat('EEE, MMM d, y').format(activeDay),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      if (daySessions.isEmpty)
                        Text(
                          'Rest day — no completed workouts.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.app.textSecondary,
                          ),
                        )
                      else
                        ...daySessions.map(
                          (s) => InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => WorkoutHistoryDetailPage(
                                    workoutSessionId: s.sessionId,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 6.h),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.routineName,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    '${s.workingSets} sets · ${WeightConverter.formatWeight(s.volumeKg, unit: unit, decimals: 0)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: context.app.textSecondary,
                                    ),
                                  ),
                                  SizedBox(width: 6.w),
                                  HugeIcon(
                                    icon: HugeIcons.strokeRoundedArrowRight01,
                                    size: 14.sp,
                                    color: context.app.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 18.h),

              // Most-Performed Exercises
              Text(
                'Most-Performed Exercises',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              if (stats.mostPerformedExercises.isEmpty)
                Text(
                  'No completed exercises yet.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: context.app.textSecondary,
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0;
                          i < stats.mostPerformedExercises.length;
                          i++) ...[
                        _MostPerformedTile(
                          item: stats.mostPerformedExercises[i],
                          unit: unit,
                          onTap: () {
                            final prs = (state).personalRecords.records;
                            ExercisePrSummary? matched;
                            for (final r in prs) {
                              if (r.exerciseId ==
                                  stats.mostPerformedExercises[i].exerciseId) {
                                matched = r;
                                break;
                              }
                            }
                            if (matched == null) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ExerciseProgressPage(
                                  exercise: matched!,
                                  weightUnit: unit,
                                ),
                              ),
                            );
                          },
                        ),
                        if (i < stats.mostPerformedExercises.length - 1)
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
        },
      ),
    );
  }
}

class _BentoMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final Color accent;

  const _BentoMetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: context.app.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                width: 8.w,
                height: 8.w,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
              fontSize: 11.5.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _YearHeatmapGrid extends StatelessWidget {
  final int year;
  final DateTime today;
  final DateTime selectedDate;
  final Map<DateTime, CalendarDayActivity> dayActivities;
  final ValueChanged<DateTime> onSelectDate;

  const _YearHeatmapGrid({
    required this.year,
    required this.today,
    required this.selectedDate,
    required this.dayActivities,
    required this.onSelectDate,
  });

  Color _cellColor(BuildContext context, int level) {
    if (level == 0) return Theme.of(context).colorScheme.surface;
    return switch (level) {
      1 => AppColors.primary.withValues(alpha: 0.25),
      2 => AppColors.primary.withValues(alpha: 0.50),
      3 => AppColors.primary.withValues(alpha: 0.75),
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final jan1 = DateTime(year, 1, 1);
    final dec31 = DateTime(year, 12, 31);
    // Align start to Monday of Jan 1's week
    final gridStart = jan1.subtract(Duration(days: jan1.weekday - 1));
    final totalDays = dec31.difference(gridStart).inDays + 1;
    final weekCols = (totalDays / 7).ceil();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: year == today.year,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(weekCols, (col) {
          return Padding(
            padding: EdgeInsets.only(right: 3.w),
            child: Column(
              children: List.generate(7, (row) {
                final day = gridStart.add(Duration(days: col * 7 + row));
                final inYear = day.year == year;
                if (!inYear) {
                  return SizedBox(width: 11.w, height: 11.w);
                }
                final activity = dayActivities[day];
                final level = activity?.intensityLevel ?? 0;
                final isToday = day == today;
                final isSelected = day == selectedDate;

                return GestureDetector(
                  onTap: () => onSelectDate(day),
                  child: Container(
                    width: 11.w,
                    height: 11.w,
                    margin: EdgeInsets.only(bottom: 3.w),
                    decoration: BoxDecoration(
                      color: _cellColor(context, level),
                      borderRadius: BorderRadius.circular(2.5.r),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.secondary
                            : (isToday
                                  ? AppColors.primary
                                  : context.app.border.withValues(alpha: 0.6)),
                        width: (isSelected || isToday) ? 1.4 : 0.6,
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}

class _MostPerformedTile extends StatelessWidget {
  final MostPerformedExercise item;
  final String unit;
  final VoidCallback? onTap;

  const _MostPerformedTile({
    required this.item,
    required this.unit,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latestText = item.latestWeightKg > 0
        ? '${WeightConverter.formatWeight(item.latestWeightKg, unit: unit)} × ${item.latestReps}'
        : '${item.latestReps} reps';

    return ListTile(
      dense: true,
      onTap: onTap,
      title: Text(
        item.exerciseName,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        '${item.sessionCount} sessions · ${item.totalCompletedSets} sets',
        style: theme.textTheme.bodySmall?.copyWith(
          color: context.app.textSecondary,
        ),
      ),
      trailing: Text(
        latestText,
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
