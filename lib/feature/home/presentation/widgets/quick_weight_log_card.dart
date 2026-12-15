import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';

class QuickWeightLogCard extends StatefulWidget {
  final BodyWeightSummary summary;
  final Future<void> Function(double weight, String unit) onLogWeight;

  const QuickWeightLogCard({
    super.key,
    required this.summary,
    required this.onLogWeight,
  });

  @override
  State<QuickWeightLogCard> createState() => _QuickWeightLogCardState();
}

class _QuickWeightLogCardState extends State<QuickWeightLogCard> {
  bool _isPressed = false;

  Future<void> _openLogSheet() async {
    HapticFeedback.selectionClick();
    final unit = widget.summary.weightUnit;
    final initialDisplayWeight = widget.summary.latestWeightKg != null
        ? WeightConverter.fromStorageKg(
            widget.summary.latestWeightKg!,
            unit: unit,
          )
        : (unit.toLowerCase() == 'lbs' ? 150.0 : 70.0);

    final controller = TextEditingController(
      text: initialDisplayWeight.toStringAsFixed(1),
    );
    String? errorText;
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            void adjust(double delta) {
              HapticFeedback.selectionClick();
              final current =
                  double.tryParse(controller.text.trim()) ??
                  initialDisplayWeight;
              final next = (current + delta).clamp(20.0, 500.0);
              setModalState(() {
                errorText = null;
                controller.text = next.toStringAsFixed(1);
                controller.selection = TextSelection.collapsed(
                  offset: controller.text.length,
                );
              });
            }

            Future<void> submit() async {
              final parsed = double.tryParse(controller.text.trim());
              if (parsed == null || parsed <= 0 || parsed > 600) {
                setModalState(() {
                  errorText = 'Enter a valid weight in $unit';
                });
                return;
              }
              setModalState(() => isSaving = true);
              HapticFeedback.lightImpact();
              await widget.onLogWeight(parsed, unit);
              if (sheetCtx.mounted) {
                Navigator.of(sheetCtx).pop();
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Log Body Weight',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Text(
                                    unit.toUpperCase(),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: sheetCtx.app.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 14.h),
                            TextField(
                              controller: controller,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => submit(),
                              onChanged: (_) {
                                if (errorText != null) {
                                  setModalState(() => errorText = null);
                                }
                              },
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: InputDecoration(
                                suffixText: unit,
                                suffixStyle: theme.textTheme.titleMedium
                                    ?.copyWith(
                                      color: sheetCtx.app.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                errorText: errorText,
                                filled: true,
                                fillColor: theme.colorScheme.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                  borderSide: BorderSide(
                                    color: sheetCtx.app.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                  borderSide: BorderSide(
                                    color: sheetCtx.app.border,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                  borderSide: const BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 12.h),
                            Row(
                              children: [
                                for (final delta in const [
                                  -0.5,
                                  -0.1,
                                  0.1,
                                  0.5,
                                ]) ...[
                                  Expanded(
                                    child: _WeightStepChip(
                                      label: delta > 0
                                          ? '+${delta.toStringAsFixed(1)}'
                                          : delta.toStringAsFixed(1),
                                      onTap: () => adjust(delta),
                                    ),
                                  ),
                                  if (delta != 0.5) SizedBox(width: 8.w),
                                ],
                              ],
                            ),
                            SizedBox(height: 16.h),
                            SizedBox(
                              width: double.infinity,
                              height: 46.h,
                              child: ElevatedButton(
                                onPressed: isSaving ? null : submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                ),
                                child: Text(
                                  isSaving ? 'Saving...' : 'Save Weight',
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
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
      },
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = widget.summary;
    final unit = summary.weightUnit;
    final hasWeight = summary.hasWeight;

    final currentText = hasWeight
        ? WeightConverter.formatWeight(summary.latestWeightKg!, unit: unit)
        : '-- $unit';

    String subtitleText;
    if (!hasWeight) {
      subtitleText = 'Tap Log Weight to track body weight';
    } else if (summary.previousWeightKg != null) {
      final prevFormatted = WeightConverter.formatWeight(
        summary.previousWeightKg!,
        unit: unit,
      );
      subtitleText = 'Previous: $prevFormatted';
    } else if (summary.latestRecordedAt != null) {
      subtitleText =
          'Logged ${DateFormat('MMM d').format(summary.latestRecordedAt!)}';
    } else {
      subtitleText = 'Latest measurement';
    }

    final deltaKg = summary.deltaKg;
    String? deltaLabel;
    Color deltaColor = context.app.textSecondary;
    if (deltaKg != null && deltaKg.abs() >= 0.05) {
      final deltaDisplay = WeightConverter.fromStorageKg(deltaKg, unit: unit);
      final sign = deltaDisplay > 0 ? '+' : '';
      deltaLabel = '$sign${deltaDisplay.toStringAsFixed(1)} $unit';
      deltaColor = deltaDisplay <= 0
          ? AppColors.success
          : AppColors.primary;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: context.app.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedWeightScale01,
                size: 20.sp,
                color: AppColors.primary,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's Weight",
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: context.app.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 2.h),
                Row(
                  children: [
                    Text(
                      currentText,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (deltaLabel != null) ...[
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: deltaColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          deltaLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: deltaColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  subtitleText,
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
          SizedBox(width: 10.w),
          GestureDetector(
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) {
              setState(() => _isPressed = false);
              _openLogSheet();
            },
            onTapCancel: () => setState(() => _isPressed = false),
            child: AnimatedScale(
              scale: _isPressed ? 0.96 : 1.0,
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOutCubic,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  'Log Weight',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightStepChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _WeightStepChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 9.h),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: context.app.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
