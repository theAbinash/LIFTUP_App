import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/measurement_converter.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_cubit.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';
import 'package:liftup/feature/profile/presentation/widgets/smooth_trend_chart.dart';

class BodyMeasurementsPage extends StatefulWidget {
  const BodyMeasurementsPage({super.key});

  @override
  State<BodyMeasurementsPage> createState() => _BodyMeasurementsPageState();
}

class _BodyMeasurementsPageState extends State<BodyMeasurementsPage> {
  Future<void> _openMeasurementSheet({
    required String partName,
    required String unit,
    BodyMeasurementEntry? existing,
  }) async {
    HapticFeedback.selectionClick();
    final initial = existing != null
        ? MeasurementConverter.fromCanonicalCm(existing.valueCm, unit: unit)
        : null;
    final controller = TextEditingController(
      text: initial != null ? initial.toStringAsFixed(1) : '',
    );
    String selectedPart = existing?.partName ?? partName;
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
                          existing != null
                              ? 'Edit $selectedPart ($unit)'
                              : 'Log $selectedPart ($unit)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        DropdownButtonFormField<String>(
                          initialValue: selectedPart,
                          items: kBodyMeasurementParts
                              .map(
                                (p) => DropdownMenuItem(value: p, child: Text(p)),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => selectedPart = val);
                            }
                          },
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                        ),
                        SizedBox(height: 12.h),
                        TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. 82.5',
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
                              if (parsed == null || parsed <= 0 || parsed > 400) {
                                setModalState(
                                  () => error = 'Enter a valid measurement',
                                );
                                return;
                              }
                              HapticFeedback.lightImpact();
                              final cubit = context.read<ProfileCubit>();
                              if (existing != null) {
                                await cubit.updateBodyMeasurement(
                                  bmId: existing.id,
                                  partName: selectedPart,
                                  value: parsed,
                                  unit: unit,
                                );
                              } else {
                                await cubit.addBodyMeasurement(
                                  partName: selectedPart,
                                  value: parsed,
                                  unit: unit,
                                );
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
                            child: Text(
                              existing != null ? 'Update' : 'Save Measurement',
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
        title: const Text('Body Measurements'),
        actions: [
          BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              if (state is! ProfileLoaded) return const SizedBox.shrink();
              return IconButton(
                onPressed: () => _openMeasurementSheet(
                  partName: state.measurements.selectedPart,
                  unit: state.measurements.measurementUnit,
                ),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedAdd01,
                  size: 20.sp,
                  color: context.colors.primary,
                ),
                tooltip: 'Log Measurement',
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
          final bm = (state as ProfileLoaded).measurements;
          final unit = bm.measurementUnit;
          final summary = bm.summariesByPart[bm.selectedPart];

          final chartPoints = bm.chartPointsForPart
              .map(
                (p) => TrendChartPoint(
                  date: p.date,
                  primaryValue: MeasurementConverter.fromCanonicalCm(
                    p.valueCm,
                    unit: unit,
                  ),
                ),
              )
              .toList(growable: false);

          final latestText = summary?.latestCm != null
              ? MeasurementConverter.formatMeasurement(
                  summary!.latestCm!,
                  unit: unit,
                )
              : '--';
          final prevText = summary?.previousCm != null
              ? MeasurementConverter.formatMeasurement(
                  summary!.previousCm!,
                  unit: unit,
                )
              : '--';
          final changeVal = bm.changeInRangeCm;
          final changeText = changeVal != null
              ? '${changeVal >= 0 ? '+' : ''}${MeasurementConverter.fromCanonicalCm(changeVal, unit: unit).toStringAsFixed(1)} $unit'
              : '--';

          return ListView(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
            children: [
              // 9 body-part pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: kBodyMeasurementParts.map((part) {
                    final selected = bm.selectedPart == part;
                    final partSummary = bm.summariesByPart[part];
                    final valLabel = partSummary?.latestCm != null
                        ? ' · ${MeasurementConverter.fromCanonicalCm(partSummary!.latestCm!, unit: unit).toStringAsFixed(1)}'
                        : '';
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.read<ProfileCubit>().selectMeasurementPart(
                            part,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: EdgeInsets.symmetric(
                            horizontal: 13.w,
                            vertical: 8.h,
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
                            '$part$valLabel',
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
              SizedBox(height: 14.h),

              // Latest / Previous / Range Change strip
              Row(
                children: [
                  Expanded(
                    child: _MeasurementStatBox(label: 'Latest', value: latestText),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _MeasurementStatBox(label: 'Previous', value: prevText),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _MeasurementStatBox(
                      label: 'Change',
                      value: changeText,
                      valueColor: changeVal == null
                          ? null
                          : (changeVal < 0
                                ? AppColors.success
                                : AppColors.primary),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // Date range filter
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: WeightTimeRange.values.map((r) {
                    final selected = bm.range == r;
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.read<ProfileCubit>().changeMeasurementRange(r);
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

              // Per-part chart using the same SmoothTrendChart design language
              SmoothTrendChart(
                points: chartPoints,
                unitLabel: unit,
                primaryLabel: bm.selectedPart,
                secondaryLabel: null,
                accentColor: AppColors.secondary,
                emptyMessage:
                    'No ${bm.selectedPart} measurements in this period. Tap + to log.',
              ),
              SizedBox(height: 20.h),

              Text(
                '${bm.selectedPart} History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              if (bm.entriesDescForPart.isEmpty)
                Text(
                  'No ${bm.selectedPart} records yet.',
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
                      for (int i = 0; i < bm.entriesDescForPart.length; i++) ...[
                        ListTile(
                          dense: true,
                          onTap: () => _openMeasurementSheet(
                            partName: bm.selectedPart,
                            unit: unit,
                            existing: bm.entriesDescForPart[i],
                          ),
                          title: Text(
                            MeasurementConverter.formatMeasurement(
                              bm.entriesDescForPart[i].valueCm,
                              unit: unit,
                            ),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            DateFormat('EEE, MMM d, y').format(
                              bm.entriesDescForPart[i].recordedAt,
                            ),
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
                            onPressed: () => context
                                .read<ProfileCubit>()
                                .deleteBodyMeasurement(
                                  bm.entriesDescForPart[i].id,
                                ),
                          ),
                        ),
                        if (i < bm.entriesDescForPart.length - 1)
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

class _MeasurementStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MeasurementStatBox({
    required this.label,
    required this.value,
    this.valueColor,
  });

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
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
