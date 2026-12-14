import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';

class PlateCalculationResult {
  final double targetKg;
  final double barKg;
  final double achievedKg;
  final double remainderKg;
  final Map<double, int> platesPerSide;

  const PlateCalculationResult({
    required this.targetKg,
    required this.barKg,
    required this.achievedKg,
    required this.remainderKg,
    required this.platesPerSide,
  });

  bool get isExact => remainderKg.abs() < 0.01;
}

class PlateCalculatorHelper {
  static const List<double> standardKgPlates = [
    25.0,
    20.0,
    15.0,
    10.0,
    5.0,
    2.5,
    1.25,
  ];

  static PlateCalculationResult calculate({
    required double targetKg,
    double barKg = 20.0,
    List<double> availablePlatesKg = standardKgPlates,
  }) {
    if (targetKg <= barKg) {
      return PlateCalculationResult(
        targetKg: targetKg,
        barKg: barKg,
        achievedKg: barKg,
        remainderKg: targetKg - barKg,
        platesPerSide: const {},
      );
    }

    final sorted = [...availablePlatesKg]..sort((a, b) => b.compareTo(a));
    double remainingPerSide = (targetKg - barKg) / 2.0;
    final perSide = <double, int>{};
    double loadedPerSide = 0.0;

    for (final plate in sorted) {
      if (plate <= 0) continue;
      final count = (remainingPerSide + 1e-6) ~/ plate;
      if (count > 0) {
        perSide[plate] = count;
        loadedPerSide += plate * count;
        remainingPerSide -= plate * count;
      }
    }

    final achieved = barKg + (loadedPerSide * 2.0);
    return PlateCalculationResult(
      targetKg: targetKg,
      barKg: barKg,
      achievedKg: achieved,
      remainderKg: targetKg - achieved,
      platesPerSide: perSide,
    );
  }
}

class PlateCalculatorSheet extends StatefulWidget {
  final double initialTargetKg;
  final String weightUnit;

  const PlateCalculatorSheet({
    super.key,
    required this.initialTargetKg,
    this.weightUnit = 'kg',
  });

  static Future<void> show(
    BuildContext context, {
    required double initialTargetKg,
    String weightUnit = 'kg',
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.app.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => PlateCalculatorSheet(
        initialTargetKg: initialTargetKg,
        weightUnit: weightUnit,
      ),
    );
  }

  @override
  State<PlateCalculatorSheet> createState() => _PlateCalculatorSheetState();
}

class _PlateCalculatorSheetState extends State<PlateCalculatorSheet> {
  late final TextEditingController _weightCtrl;
  double _barKg = 20.0;
  late String _unit;

  @override
  void initState() {
    super.initState();
    _unit = widget.weightUnit;
    final displayWeight = WeightConverter.fromStorageKg(
      widget.initialTargetKg > 0 ? widget.initialTargetKg : 60.0,
      unit: _unit,
    );
    _weightCtrl = TextEditingController(
      text: displayWeight % 1 == 0
          ? displayWeight.toInt().toString()
          : displayWeight.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  Color _plateColor(double kg) {
    if (kg >= 25) return AppColors.error;
    if (kg >= 20) return AppColors.primary;
    if (kg >= 15) return AppColors.warning;
    if (kg >= 10) return AppColors.success;
    return context.colors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final inputVal = double.tryParse(_weightCtrl.text.trim()) ?? 0.0;
    final targetKg = WeightConverter.toStorageKg(inputVal, unit: _unit);
    final result = PlateCalculatorHelper.calculate(
      targetKg: targetKg,
      barKg: _barKg,
    );
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16.w,
          12.h,
          16.w,
          MediaQuery.of(context).viewInsets.bottom + 20.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: context.app.border,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            Row(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedDumbbell01,
                  size: 20.sp,
                  color: context.colors.primary,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    'Barbell Plate Calculator',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'kg', label: Text('kg')),
                    ButtonSegment(value: 'lbs', label: Text('lbs')),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (s) {
                    setState(() {
                      final newUnit = s.first;
                      final currentKg = WeightConverter.toStorageKg(
                        double.tryParse(_weightCtrl.text.trim()) ?? 0.0,
                        unit: _unit,
                      );
                      _unit = newUnit;
                      final converted = WeightConverter.fromStorageKg(
                        currentKg,
                        unit: _unit,
                      );
                      _weightCtrl.text = converted % 1 == 0
                          ? converted.toInt().toString()
                          : converted.toStringAsFixed(1);
                    });
                  },
                ),
              ],
            ),
            SizedBox(height: 14.h),
            TextField(
              controller: _weightCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Target Total Weight ($_unit)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 12.h),
            Text(
              'Bar Weight',
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.app.textSecondary,
              ),
            ),
            SizedBox(height: 6.h),
            Wrap(
              spacing: 8.w,
              children: [20.0, 15.0, 10.0, 0.0].map((bar) {
                return ChoiceChip(
                  label: Text('${bar.toInt()} kg'),
                  selected: _barKg == bar,
                  onSelected: (_) => setState(() => _barKg = bar),
                );
              }).toList(),
            ),
            SizedBox(height: 16.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: context.app.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Per Side',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: context.app.textSecondary,
                        ),
                      ),
                      Text(
                        'Total: ${WeightConverter.formatWeight(result.achievedKg, unit: _unit)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.colors.primary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  if (result.platesPerSide.isEmpty)
                    Text(
                      targetKg <= _barKg
                          ? 'Target weight is less than or equal to the bar (${_barKg.toInt()} kg).'
                          : 'No plates needed.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: result.platesPerSide.entries.map((entry) {
                        final color = _plateColor(entry.key);
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: color.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            '${entry.value} × ${entry.key % 1 == 0 ? entry.key.toInt() : entry.key} kg',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  if (!result.isExact && targetKg > _barKg) ...[
                    SizedBox(height: 10.h),
                    Text(
                      'Exact weight cannot be matched with standard plates (difference: ${result.remainderKg.toStringAsFixed(2)} kg).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
