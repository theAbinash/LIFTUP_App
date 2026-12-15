import 'dart:ui';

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
import 'package:liftup/feature/home/presentation/bloc/home_cubit.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';
import 'package:liftup/feature/profile/presentation/widgets/smooth_trend_chart.dart';

class BodyWeightPage extends StatefulWidget {
  const BodyWeightPage({super.key});

  @override
  State<BodyWeightPage> createState() => _BodyWeightPageState();
}

class _BodyWeightPageState extends State<BodyWeightPage> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().loadProfile();
  }

  Future<void> _openLogWeightSheet(BodyWeightAnalytics analytics) async {
    HapticFeedback.selectionClick();
    final unit = analytics.weightUnit;
    final latestKg = analytics.entriesDesc.isNotEmpty
        ? analytics.entriesDesc.first.weightKg
        : null;
    final initial = latestKg != null
        ? WeightConverter.fromStorageKg(latestKg, unit: unit)
        : (unit.toLowerCase() == 'lbs' ? 150.0 : 70.0);

    final controller = TextEditingController(text: initial.toStringAsFixed(1));
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 20.h),
                  decoration: BoxDecoration(
                    color: sheetCtx.app.card.withValues(
                      alpha: isDark ? 0.94 : 0.97,
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24.r),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Log Body Weight ($unit)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            suffixText: unit,
                            errorText: error,
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 16.h),
                        SizedBox(
                          width: double.infinity,
                          height: 46.h,
                          child: ElevatedButton(
                            onPressed: () async {
                              final parsed = double.tryParse(
                                controller.text.trim(),
                              );
                              if (parsed == null || parsed <= 0 || parsed > 600) {
                                setModalState(
                                  () => error = 'Enter a valid weight',
                                );
                                return;
                              }
                              HapticFeedback.lightImpact();
                              await context.read<ProfileCubit>().addBodyWeight(
                                weight: parsed,
                                unit: unit,
                              );
                              if (mounted) {
                                context.read<HomeCubit>().loadDashboard();
                              }
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: const Text('Save Measurement'),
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
    controller.dispose();
  }

  Future<void> _openGoalWeightSheet(BodyWeightAnalytics analytics) async {
    HapticFeedback.selectionClick();
    final unit = analytics.weightUnit;
    final currentGoalKg = analytics.goalProgress.goalWeightKg;
    final initial = currentGoalKg != null
        ? WeightConverter.fromStorageKg(currentGoalKg, unit: unit)
        : (analytics.entriesDesc.isNotEmpty
              ? WeightConverter.fromStorageKg(
                  analytics.entriesDesc.first.weightKg,
                  unit: unit,
                )
              : (unit.toLowerCase() == 'lbs' ? 150.0 : 68.0));

    final controller = TextEditingController(text: initial.toStringAsFixed(1));
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 20.h),
                  decoration: BoxDecoration(
                    color: sheetCtx.app.card.withValues(
                      alpha: isDark ? 0.94 : 0.97,
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24.r),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Set Goal Weight ($unit)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            suffixText: unit,
                            errorText: error,
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 14.h),
                        Row(
                          children: [
                            if (currentGoalKg != null) ...[
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await context
                                        .read<ProfileCubit>()
                                        .updateGoalWeight(
                                          goalWeight: null,
                                          unit: unit,
                                        );
                                    if (sheetCtx.mounted) {
                                      Navigator.pop(sheetCtx);
                                    }
                                  },
                                  child: const Text('Clear'),
                                ),
                              ),
                              SizedBox(width: 10.w),
                            ],
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () async {
                                  final parsed = double.tryParse(
                                    controller.text.trim(),
                                  );
                                  if (parsed == null ||
                                      parsed <= 0 ||
                                      parsed > 600) {
                                    setModalState(
                                      () => error = 'Enter a valid weight',
                                    );
                                    return;
                                  }
                                  HapticFeedback.lightImpact();
                                  await context
                                      .read<ProfileCubit>()
                                      .updateGoalWeight(
                                        goalWeight: parsed,
                                        unit: unit,
                                      );
                                  if (sheetCtx.mounted) {
                                    Navigator.pop(sheetCtx);
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Save Goal'),
                              ),
                            ),
                          ],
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
    controller.dispose();
  }

  String _rangeLabel(WeightTimeRange r) => switch (r) {
    WeightTimeRange.week => '1W',
    WeightTimeRange.month => '1M',
    WeightTimeRange.threeMonths => '3M',
    WeightTimeRange.sixMonths => '6M',
    WeightTimeRange.year => '1Y',
    WeightTimeRange.all => 'All',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Body Weight & Goal'),
        actions: [
          BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              if (state is! ProfileLoaded) return const SizedBox.shrink();
              return IconButton(
                onPressed: () => _openLogWeightSheet(state.bodyWeight),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedAdd01,
                  size: 20.sp,
                  color: context.colors.primary,
                ),
                tooltip: 'Log Weight',
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          if (state is ProfileLoading || state is ProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ProfileError) {
            return Center(child: Text(state.message));
          }
          final analytics = (state as ProfileLoaded).bodyWeight;
          final unit = analytics.weightUnit;
          final gp = analytics.goalProgress;

          final chartPoints = analytics.chartPoints
              .map(
                (p) => TrendChartPoint(
                  date: p.date,
                  primaryValue: WeightConverter.fromStorageKg(
                    p.movingAvg7dKg,
                    unit: unit,
                  ),
                  secondaryValue: WeightConverter.fromStorageKg(
                    p.rawWeightKg,
                    unit: unit,
                  ),
                ),
              )
              .toList(growable: false);

          return ListView(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
            children: [
              // Goal Weight Card
              _GoalWeightCard(
                goalProgress: gp,
                unit: unit,
                onEditGoal: () => _openGoalWeightSheet(analytics),
              ),
              SizedBox(height: 16.h),

              // Time range selector
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: WeightTimeRange.values.map((r) {
                    final selected = analytics.range == r;
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.read<ProfileCubit>().changeWeightRange(r);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 7.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : context.app.card,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : context.app.border,
                            ),
                          ),
                          child: Text(
                            _rangeLabel(r),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: selected
                                  ? Colors.white
                                  : context.app.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 12.h),

              // Smooth 7d Moving Average + Raw Chart
              SmoothTrendChart(
                points: chartPoints,
                unitLabel: unit,
                primaryLabel: '7d Avg',
                secondaryLabel: 'Raw',
                emptyMessage:
                    'No weight measurements in this period. Tap + to log your weight.',
              ),
              SizedBox(height: 12.h),

              // Min / Max / Change 3-column summary
              if (analytics.minWeightKg != null)
                Row(
                  children: [
                    Expanded(
                      child: _MiniStatBox(
                        label: 'Min',
                        value: WeightConverter.formatWeight(
                          analytics.minWeightKg!,
                          unit: unit,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _MiniStatBox(
                        label: 'Max',
                        value: WeightConverter.formatWeight(
                          analytics.maxWeightKg!,
                          unit: unit,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _MiniStatBox(
                        label: 'Change',
                        value: analytics.overallChangeKg != null
                            ? '${analytics.overallChangeKg! >= 0 ? '+' : ''}${WeightConverter.fromStorageKg(analytics.overallChangeKg!, unit: unit).toStringAsFixed(1)} $unit'
                            : '--',
                      ),
                    ),
                  ],
                ),

              SizedBox(height: 20.h),
              Text(
                'History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              if (analytics.entriesDesc.isEmpty)
                Text(
                  'No body weight records yet.',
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
                      for (int i = 0; i < analytics.entriesDesc.length; i++) ...[
                        _WeightHistoryTile(
                          entry: analytics.entriesDesc[i],
                          unit: unit,
                          onDelete: () async {
                            await context.read<ProfileCubit>().deleteBodyWeight(
                              analytics.entriesDesc[i].id,
                            );
                            if (context.mounted) {
                              context.read<HomeCubit>().loadDashboard();
                            }
                          },
                        ),
                        if (i < analytics.entriesDesc.length - 1)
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

class _GoalWeightCard extends StatelessWidget {
  final GoalWeightProgress goalProgress;
  final String unit;
  final VoidCallback onEditGoal;

  const _GoalWeightCard({
    required this.goalProgress,
    required this.unit,
    required this.onEditGoal,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentText = goalProgress.currentWeightKg != null
        ? WeightConverter.formatWeight(goalProgress.currentWeightKg!, unit: unit)
        : '--';
    final goalText = goalProgress.goalWeightKg != null
        ? WeightConverter.formatWeight(goalProgress.goalWeightKg!, unit: unit)
        : 'Not set';

    String statusLine = 'Set a target weight to track your progress.';
    if (goalProgress.hasGoal && goalProgress.currentWeightKg != null) {
      if (goalProgress.isGoalReached) {
        statusLine = 'Target weight reached!';
      } else if (goalProgress.remainingKg != null) {
        statusLine =
            '${WeightConverter.formatWeight(goalProgress.remainingKg!, unit: unit)} to go';
      }
    }

    final weeklyRateText = goalProgress.weeklyRateKg != null
        ? '${goalProgress.weeklyRateKg! >= 0 ? '+' : ''}${WeightConverter.fromStorageKg(goalProgress.weeklyRateKg!, unit: unit).toStringAsFixed(2)} $unit/wk'
        : 'Need more data';

    return Container(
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
                'Goal Weight',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton(
                onPressed: onEditGoal,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(goalProgress.hasGoal ? 'Edit Goal' : 'Set Goal'),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            'Current: $currentText',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            'Target: $goalText · $statusLine',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
            ),
          ),
          if (goalProgress.progressFraction != null) ...[
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(6.r),
              child: LinearProgressIndicator(
                value: goalProgress.progressFraction!,
                minHeight: 7.h,
                backgroundColor: context.app.border,
                valueColor: AlwaysStoppedAnimation<Color>(
                  goalProgress.isMovingTowardGoal
                      ? AppColors.success
                      : AppColors.secondary,
                ),
              ),
            ),
          ],
          if (goalProgress.startingWeightKg != null) ...[
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Start: ${WeightConverter.formatWeight(goalProgress.startingWeightKg!, unit: unit)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: context.app.textSecondary,
                  ),
                ),
                Text(
                  'Rate: $weeklyRateText',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: context.app.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: context.app.textSecondary,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightHistoryTile extends StatelessWidget {
  final BodyWeightEntry entry;
  final String unit;
  final VoidCallback onDelete;

  const _WeightHistoryTile({
    required this.entry,
    required this.unit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      title: Text(
        WeightConverter.formatWeight(entry.weightKg, unit: unit),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        DateFormat('EEE, MMM d, y · h:mm a').format(entry.recordedAt),
        style: theme.textTheme.bodySmall?.copyWith(
          color: context.app.textSecondary,
        ),
      ),
      trailing: IconButton(
        icon: HugeIcon(
          icon: HugeIcons.strokeRoundedDelete02,
          size: 18.sp,
          color: context.app.textSecondary,
        ),
        onPressed: onDelete,
      ),
    );
  }
}
