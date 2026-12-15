import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';

class MuscleDistributionPage extends StatelessWidget {
  const MuscleDistributionPage({super.key});

  Future<void> _openTargetSheet(
    BuildContext context,
    int currentMin,
    int currentMax,
  ) async {
    HapticFeedback.selectionClick();
    int minVal = currentMin;
    int maxVal = currentMax;

    await showModalBottomSheet<void>(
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
                padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 20.h),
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
                        'Weekly Reference Range',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'General working-set guidance per muscle group per week.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: sheetCtx.app.textSecondary,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        '$minVal – $maxVal working sets / week',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      RangeSlider(
                        values: RangeValues(
                          minVal.toDouble(),
                          maxVal.toDouble(),
                        ),
                        min: 4,
                        max: 30,
                        divisions: 26,
                        activeColor: AppColors.primary,
                        onChanged: (rv) {
                          setModalState(() {
                            minVal = rv.start.round();
                            maxVal = rv.end.round();
                            if (maxVal <= minVal) {
                              maxVal = (minVal + 2).clamp(6, 30);
                            }
                          });
                        },
                      ),
                      SizedBox(height: 12.h),
                      SizedBox(
                        width: double.infinity,
                        height: 46.h,
                        child: ElevatedButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context
                                .read<ProfileCubit>()
                                .updateVolumeGuidanceRange(minVal, maxVal);
                            Navigator.pop(sheetCtx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: const Text('Apply Range'),
                        ),
                      ),
                    ],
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

    return AppScaffold(
      appBar: AppBar(title: const Text('Muscle Distribution')),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          if (state is ProfileLoading || state is ProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ProfileError) {
            return Center(child: Text(state.message));
          }
          final dist = (state as ProfileLoaded).muscleDistribution;
          final isWeekly = dist.period == MuscleDistributionPeriod.thisWeek;
          final minTarget = dist.weeklyMinTarget;
          final maxTarget = dist.weeklyMaxTarget;

          double maxAxis = isWeekly ? maxTarget.toDouble() : 40.0;
          for (final item in dist.items) {
            if (item.workingSets > maxAxis) maxAxis = item.workingSets;
          }

          return ListView(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
            children: [
              // Period Toggle + Configurable Range Chip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _PeriodSegmentedControl(
                    isWeekly: isWeekly,
                    onChanged: (weekly) {
                      HapticFeedback.selectionClick();
                      context.read<ProfileCubit>().changeMusclePeriod(
                        weekly
                            ? MuscleDistributionPeriod.thisWeek
                            : MuscleDistributionPeriod.thisMonth,
                      );
                    },
                  ),
                  if (isWeekly)
                    InkWell(
                      onTap: () =>
                          _openTargetSheet(context, minTarget, maxTarget),
                      borderRadius: BorderRadius.circular(12.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: context.app.card,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: context.app.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedSlidersHorizontal,
                              size: 14.sp,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              '$minTarget–$maxTarget sets',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 14.h),

              if (dist.items.isEmpty)
                Container(
                  padding: EdgeInsets.all(24.w),
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Text(
                    'No completed working sets recorded for ${isWeekly ? "this week" : "this month"} yet.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.app.textSecondary,
                    ),
                  ),
                )
              else
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: context.app.card,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: context.app.border),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < dist.items.length; i++) ...[
                        _MuscleBarRow(
                          item: dist.items[i],
                          maxAxis: maxAxis,
                          isWeekly: isWeekly,
                          minTarget: minTarget,
                          maxTarget: maxTarget,
                        ),
                        if (i < dist.items.length - 1) SizedBox(height: 14.h),
                      ],
                    ],
                  ),
                ),

              SizedBox(height: 14.h),
              Text(
                'Primary muscles count as 1.0 set and secondary muscles as 0.5 sets (warm-ups excluded). The 10–20 sets/week band is a general reference, not individualized coaching or medical advice.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.app.textSecondary,
                  fontSize: 11.5.sp,
                  height: 1.4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PeriodSegmentedControl extends StatelessWidget {
  final bool isWeekly;
  final ValueChanged<bool> onChanged;

  const _PeriodSegmentedControl({
    required this.isWeekly,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: context.app.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegItem(
            label: 'This Week',
            selected: isWeekly,
            theme: theme,
            onTap: () => onChanged(true),
          ),
          _SegItem(
            label: 'This Month',
            selected: !isWeekly,
            theme: theme,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _SegItem extends StatelessWidget {
  final String label;
  final bool selected;
  final ThemeData theme;
  final VoidCallback onTap;

  const _SegItem({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9.r),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected ? Colors.white : context.app.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MuscleBarRow extends StatelessWidget {
  final MuscleGroupVolumeItem item;
  final double maxAxis;
  final bool isWeekly;
  final int minTarget;
  final int maxTarget;

  const _MuscleBarRow({
    required this.item,
    required this.maxAxis,
    required this.isWeekly,
    required this.minTarget,
    required this.maxTarget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = item.statusForRange(minTarget, maxTarget);

    final Color barColor;
    final String statusLabel;
    if (!isWeekly) {
      barColor = AppColors.primary;
      statusLabel = '';
    } else {
      switch (status) {
        case VolumeGuidanceStatus.underTarget:
          barColor = AppColors.secondary;
          statusLabel = 'Under';
          break;
        case VolumeGuidanceStatus.withinRange:
          barColor = AppColors.success;
          statusLabel = 'In range';
          break;
        case VolumeGuidanceStatus.aboveRange:
          barColor = AppColors.primary;
          statusLabel = 'High';
          break;
      }
    }

    final setsText = item.workingSets % 1 == 0
        ? item.workingSets.toInt().toString()
        : item.workingSets.toStringAsFixed(1);
    final fraction = (item.workingSets / maxAxis).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              item.displayName,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isWeekly) ...[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 7.w,
                      vertical: 2.h,
                    ),
                    decoration: BoxDecoration(
                      color: barColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      statusLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: barColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                ],
                Text(
                  '$setsText sets',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
        SizedBox(height: 6.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(5.r),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8.h,
            backgroundColor: theme.colorScheme.surface,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}
