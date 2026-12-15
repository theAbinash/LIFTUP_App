import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/presentation/widgets/smooth_trend_chart.dart';

class ExerciseProgressPage extends StatefulWidget {
  final ExercisePrSummary exercise;
  final String weightUnit;

  const ExerciseProgressPage({
    super.key,
    required this.exercise,
    required this.weightUnit,
  });

  @override
  State<ExerciseProgressPage> createState() => _ExerciseProgressPageState();
}

class _ExerciseProgressPageState extends State<ExerciseProgressPage> {
  late ExerciseProgressMetric _metric;
  WeightTimeRange _range = WeightTimeRange.threeMonths;

  @override
  void initState() {
    super.initState();
    _metric = widget.exercise.isRepsOnly
        ? ExerciseProgressMetric.maxReps
        : ExerciseProgressMetric.estOneRepMax;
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
    final ex = widget.exercise;
    final unit = widget.weightUnit;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final cutoff = switch (_range) {
      WeightTimeRange.week => today.subtract(const Duration(days: 6)),
      WeightTimeRange.month => today.subtract(const Duration(days: 29)),
      WeightTimeRange.threeMonths => today.subtract(const Duration(days: 89)),
      WeightTimeRange.sixMonths => today.subtract(const Duration(days: 179)),
      WeightTimeRange.year => today.subtract(const Duration(days: 364)),
      WeightTimeRange.all => null,
    };

    final filteredAsc = ex.historyPointsAsc
        .where((p) {
          if (cutoff == null) return true;
          final d = DateTime(p.date.year, p.date.month, p.date.day);
          return !d.isBefore(cutoff);
        })
        .toList(growable: false);

    final chartPoints = filteredAsc
        .map((p) {
          final double val;
          switch (_metric) {
            case ExerciseProgressMetric.maxWeight:
              val = WeightConverter.fromStorageKg(p.maxWeightKg, unit: unit);
              break;
            case ExerciseProgressMetric.estOneRepMax:
              val = WeightConverter.fromStorageKg(p.est1RmKg, unit: unit);
              break;
            case ExerciseProgressMetric.maxReps:
              val = p.maxReps.toDouble();
              break;
          }
          return TrendChartPoint(date: p.date, primaryValue: val);
        })
        .toList(growable: false);

    final metricLabel = switch (_metric) {
      ExerciseProgressMetric.maxWeight => 'Max Weight',
      ExerciseProgressMetric.estOneRepMax => 'Est. 1RM',
      ExerciseProgressMetric.maxReps => 'Max Reps',
    };

    final chartUnit =
        _metric == ExerciseProgressMetric.maxReps ? 'reps' : unit;

    return AppScaffold(
      appBar: AppBar(title: Text(ex.exerciseName)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
        children: [
          // PR Summary Boxes
          Row(
            children: [
              if (!ex.isRepsOnly) ...[
                Expanded(
                  child: _PrStatTile(
                    label: 'Heaviest',
                    value: WeightConverter.formatWeight(
                      ex.heaviestWeightKg,
                      unit: unit,
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _PrStatTile(
                    label: 'Est. 1RM',
                    value: WeightConverter.formatWeight(
                      ex.est1RmKg,
                      unit: unit,
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
              ],
              Expanded(
                child: _PrStatTile(
                  label: 'Best Reps',
                  value: '${ex.maxReps} reps',
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),

          // Metric Switcher
          if (!ex.isRepsOnly) ...[
            Row(
              children: [
                _MetricChip(
                  label: 'Est. 1RM',
                  selected: _metric == ExerciseProgressMetric.estOneRepMax,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                      () => _metric = ExerciseProgressMetric.estOneRepMax,
                    );
                  },
                ),
                SizedBox(width: 8.w),
                _MetricChip(
                  label: 'Max Weight',
                  selected: _metric == ExerciseProgressMetric.maxWeight,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _metric = ExerciseProgressMetric.maxWeight);
                  },
                ),
                SizedBox(width: 8.w),
                _MetricChip(
                  label: 'Max Reps',
                  selected: _metric == ExerciseProgressMetric.maxReps,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _metric = ExerciseProgressMetric.maxReps);
                  },
                ),
              ],
            ),
            SizedBox(height: 10.h),
          ],

          // Date range selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: WeightTimeRange.values.map((r) {
                final selected = _range == r;
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _range = r);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : context.app.card,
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

          SmoothTrendChart(
            points: chartPoints,
            unitLabel: chartUnit,
            primaryLabel: metricLabel,
            secondaryLabel: null,
            decimals: _metric == ExerciseProgressMetric.maxReps ? 0 : 1,
            emptyMessage: 'No sessions recorded in this date range.',
          ),
          if (!ex.isRepsOnly) ...[
            SizedBox(height: 8.h),
            Text(
              'Estimated 1RM uses the Epley formula: Weight × (1 + Reps / 30).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.app.textSecondary,
                fontSize: 11.sp,
              ),
            ),
          ],

          SizedBox(height: 20.h),
          Text(
            'Session History',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 8.h),
          if (filteredAsc.isEmpty)
            Text(
              'No sessions in this range.',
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
                  for (int i = filteredAsc.length - 1; i >= 0; i--) ...[
                    ListTile(
                      dense: true,
                      title: Text(
                        ex.isRepsOnly
                            ? '${filteredAsc[i].maxReps} reps'
                            : '${WeightConverter.formatWeight(filteredAsc[i].bestSetWeightKg, unit: unit)} × ${filteredAsc[i].bestSetReps} reps',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        DateFormat('EEE, MMM d, y').format(filteredAsc[i].date),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                      trailing: !ex.isRepsOnly
                          ? Text(
                              'Est. ${WeightConverter.formatWeight(filteredAsc[i].est1RmKg, unit: unit, decimals: 0)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: context.app.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : null,
                    ),
                    if (i > 0)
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
      ),
    );
  }
}

class _PrStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _PrStatTile({required this.label, required this.value});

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

class _MetricChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MetricChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : context.app.card,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: selected ? AppColors.primary : context.app.border,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected ? AppColors.primary : context.app.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
