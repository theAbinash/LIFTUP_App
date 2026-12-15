import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/measurement_converter.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';
import 'package:liftup/feature/profile/presentation/pages/body_measurements_page.dart';
import 'package:liftup/feature/profile/presentation/pages/body_weight_page.dart';
import 'package:liftup/feature/profile/presentation/pages/exercise_progress_page.dart';
import 'package:liftup/feature/profile/presentation/pages/muscle_distribution_page.dart';
import 'package:liftup/feature/profile/presentation/pages/personal_records_page.dart';
import 'package:liftup/feature/profile/presentation/pages/progress_photos_page.dart';
import 'package:liftup/feature/profile/presentation/pages/training_analytics_page.dart';
import 'package:liftup/feature/profile/presentation/widgets/workout_streak_card.dart';

class ProfileStatisticTab extends StatelessWidget {
  const ProfileStatisticTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, pState) {
        final loaded = pState is ProfileLoaded ? pState : null;
        final bw = loaded?.bodyWeight;
        final bm = loaded?.measurements;
        final md = loaded?.muscleDistribution;
        final stats = loaded?.trainingStats;
        final prs = loaded?.personalRecords;
        final photos = loaded?.progressPhotos ?? const [];

        final unit = bw?.weightUnit ?? 'kg';
        final currentWeightText = bw?.goalProgress.currentWeightKg != null
            ? WeightConverter.formatWeight(
                bw!.goalProgress.currentWeightKg!,
                unit: unit,
              )
            : '-- $unit';
        final weightSub = bw?.goalProgress.goalWeightKg != null
            ? 'Goal ${WeightConverter.formatWeight(bw!.goalProgress.goalWeightKg!, unit: unit)}'
            : '7d moving avg';

        final topMuscle = (md != null && md.items.isNotEmpty)
            ? md.items.first
            : null;
        final muscleValue = topMuscle != null
            ? '${topMuscle.workingSets.toStringAsFixed(0)} sets'
            : '0 sets';
        final muscleSub = topMuscle != null
            ? '${topMuscle.displayName} this wk'
            : 'Muscle balance';

        final trackedCount = bm?.trackedPartsCount ?? 0;
        final waist = bm?.summariesByPart['Waist'];
        final measValue = '$trackedCount / 9';
        final measSub = waist?.latestCm != null
            ? 'Waist ${MeasurementConverter.formatMeasurement(waist!.latestCm!, unit: bm!.measurementUnit)}'
            : 'Body measurements';

        final totals = stats?.totals;
        final trainValue = '${totals?.totalWorkouts ?? 0}';
        final trainSub =
            '${totals?.totalHours.toStringAsFixed(1) ?? "0.0"}h · ${totals?.weeklyStreak ?? 0}w streak';

        final streak = totals?.weeklyStreak ?? 0;
        final bannerText = streak > 0
            ? 'Your weekly goal streak is $streak ${streak == 1 ? "week" : "weeks"} strong'
            : (totals != null && totals.totalWorkouts > 0)
            ? '${totals.totalWorkouts} completed workouts logged so far'
            : 'Complete workouts to build your long-term progress';

        return Column(
          children: [
            // Reference 2: Top status pill banner
            _BentoStatusPill(
              text: bannerText,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TrainingAnalyticsPage(),
                  ),
                );
              },
            ),
            SizedBox(height: 12.h),

            // Reference 2: 2x2 Apple Bento Grid
            Row(
              children: [
                Expanded(
                  child: _BentoTile(
                    title: 'Body Weight',
                    value: currentWeightText,
                    subtitle: weightSub,
                    accent: AppColors.primary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BodyWeightPage()),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _BentoTile(
                    title: 'Muscles',
                    value: muscleValue,
                    subtitle: muscleSub,
                    accent: AppColors.secondary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MuscleDistributionPage(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: _BentoTile(
                    title: 'Measurements',
                    value: measValue,
                    subtitle: measSub,
                    accent: AppColors.success,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BodyMeasurementsPage(),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _BentoTile(
                    title: 'Training',
                    value: trainValue,
                    subtitle: trainSub,
                    accent: AppColors.warning,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TrainingAnalyticsPage(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),

            // Personal Records & Exercise Progress Row
            _CompactLinkCard(
              icon: HugeIcons.strokeRoundedChampion,
              accent: AppColors.secondary,
              title: 'Personal Records & Progress',
              subtitle: (prs == null || prs.records.isEmpty)
                  ? 'Track heaviest lifts & Est. 1RM'
                  : '${prs.records.length} exercises tracked · View charts',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PersonalRecordsPage(),
                ),
              ),
            ),
            SizedBox(height: 10.h),

            // Private Progress Photos Row
            _CompactLinkCard(
              icon: HugeIcons.strokeRoundedCamera01,
              accent: AppColors.success,
              title: 'Progress Photos',
              subtitle: photos.isEmpty
                  ? 'Private on-device transformation photos'
                  : '${photos.length} private photos · Compare progress',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProgressPhotosPage(),
                ),
              ),
            ),
            SizedBox(height: 14.h),

            const WorkoutStreakCard(),
            SizedBox(height: 4.h),
            Text(
              'Tap any card to explore detailed charts & history.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.app.textSecondary,
                fontSize: 11.5.sp,
              ),
            ),
          ],
        );
      },
    );
  }
}

class ProfileTrainingTab extends StatelessWidget {
  const ProfileTrainingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, pState) {
        final loaded = pState is ProfileLoaded ? pState : null;
        final stats = loaded?.trainingStats;
        final totals = stats?.totals;
        final unit = totals?.weightUnit ?? 'kg';
        final topExercises =
            stats?.mostPerformedExercises.take(4).toList() ?? const [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reference 3: Crisp typographic 2x2 all-time stats card
            Container(
              padding: EdgeInsets.all(18.w),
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
                        'All-Time Training',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TrainingAnalyticsPage(),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Calendar'),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      Expanded(
                        child: _TypographicStat(
                          value: '${totals?.totalWorkouts ?? 0}',
                          label: 'WORKOUTS',
                        ),
                      ),
                      Expanded(
                        child: _TypographicStat(
                          value:
                              '${totals?.totalHours.toStringAsFixed(1) ?? "0.0"}h',
                          label: 'HOURS',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      Expanded(
                        child: _TypographicStat(
                          value: WeightConverter.formatWeight(
                            totals?.totalVolumeKg ?? 0.0,
                            unit: unit,
                            decimals: 0,
                          ),
                          label: 'VOLUME',
                        ),
                      ),
                      Expanded(
                        child: _TypographicStat(
                          value: '${totals?.totalReps ?? 0}',
                          label: 'TOTAL REPS',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            if (topExercises.isNotEmpty) ...[
              Text(
                'Top Exercises',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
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
                    for (int i = 0; i < topExercises.length; i++) ...[
                      ListTile(
                        dense: true,
                        title: Text(
                          topExercises[i].exerciseName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${topExercises[i].sessionCount} sessions · ${topExercises[i].totalCompletedSets} sets',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.app.textSecondary,
                          ),
                        ),
                        trailing: HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowRight01,
                          size: 16.sp,
                          color: context.app.textSecondary,
                        ),
                        onTap: () {
                          final prs = loaded?.personalRecords.records ?? const [];
                          ExercisePrSummary? matched;
                          for (final r in prs) {
                            if (r.exerciseId == topExercises[i].exerciseId) {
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
                      if (i < topExercises.length - 1)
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
          ],
        );
      },
    );
  }
}

class ProfileChallengesTab extends StatelessWidget {
  const ProfileChallengesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, pState) {
        final loaded = pState is ProfileLoaded ? pState : null;
        final totals = loaded?.trainingStats.totals;
        final workouts = totals?.totalWorkouts ?? 0;
        final streak = totals?.weeklyStreak ?? 0;
        final prCount = loaded?.personalRecords.records.length ?? 0;
        final hasBody = (loaded?.bodyWeight.entriesDesc.isNotEmpty ?? false);

        final milestones = [
          (
            title: 'First Step',
            subtitle: 'Complete your first workout',
            unlocked: workouts >= 1,
          ),
          (
            title: '10-Session Club',
            subtitle: 'Complete 10 workouts ($workouts/10)',
            unlocked: workouts >= 10,
          ),
          (
            title: '4-Week Consistency',
            subtitle: 'Hit your weekly goal 4 weeks in a row ($streak/4)',
            unlocked: streak >= 4,
          ),
          (
            title: 'Strength Tracker',
            subtitle: 'Record working sets on 5+ exercises ($prCount/5)',
            unlocked: prCount >= 5,
          ),
          (
            title: 'Body Tracker',
            subtitle: 'Log your body weight trend',
            unlocked: hasBody,
          ),
        ];

        return Column(
          children: milestones
              .map(
                (m) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: Container(
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: context.app.card,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: m.unlocked
                            ? AppColors.success.withValues(alpha: 0.45)
                            : context.app.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38.w,
                          height: 38.w,
                          decoration: BoxDecoration(
                            color: (m.unlocked
                                    ? AppColors.success
                                    : context.app.border)
                                .withValues(alpha: m.unlocked ? 0.16 : 0.35),
                            borderRadius: BorderRadius.circular(11.r),
                          ),
                          child: Center(
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedAward01,
                              size: 18.sp,
                              color: m.unlocked
                                  ? AppColors.success
                                  : context.app.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                m.subtitle,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: context.app.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        if (m.unlocked)
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedTick02,
                            size: 18.sp,
                            color: AppColors.success,
                          ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _BentoStatusPill extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _BentoStatusPill({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(18.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.success.withValues(alpha: 0.14),
              context.app.card,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: context.app.border),
        ),
        child: Row(
          children: [
            Container(
              width: 30.w,
              height: 30.w,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedChampion,
                  size: 16.sp,
                  color: AppColors.success,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            HugeIcon(
              icon: HugeIcons.strokeRoundedArrowRight01,
              size: 16.sp,
              color: context.app.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoTile extends StatefulWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _BentoTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_BentoTile> createState() => _BentoTileState();
}

class _BentoTileState extends State<_BentoTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.app.card,
                widget.accent.withValues(alpha: 0.12),
              ],
            ),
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
                    widget.title,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: context.app.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedArrowRight01,
                    size: 14.sp,
                    color: context.app.textSecondary,
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              Text(
                widget.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                widget.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.app.textSecondary,
                  fontSize: 11.5.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactLinkCard extends StatelessWidget {
  final List<List<dynamic>> icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CompactLinkCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(18.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: context.app.card,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: context.app.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11.r),
              ),
              child: Center(
                child: HugeIcon(icon: icon, size: 18.sp, color: accent),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            HugeIcon(
              icon: HugeIcons.strokeRoundedArrowRight01,
              size: 16.sp,
              color: context.app.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypographicStat extends StatelessWidget {
  final String value;
  final String label;

  const _TypographicStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
            letterSpacing: 0.7,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
