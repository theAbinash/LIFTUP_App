import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/buttons/app_check_button.dart';
import 'package:liftup/core/widgets/input_text_field/app_input_field.dart';
import 'package:liftup/feature/workout/presentation/controllers/exercise_set_controller.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/exercise_previous_value.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/exercise_table_row.dart';

class WorkoutSetRow extends StatelessWidget {
  final ExerciseSetController controller;
  final int setNumber;
  final ExerciseTableLayout layout;

  final double? previousWeight;
  final int? previousReps;
  final int? previousDistance;
  final int? previousDuration;

  final bool isCompleted;
  final bool isEven;
  final String setType;
  final double? rpe;

  final ValueChanged<String>? onWeightChanged;
  final ValueChanged<String>? onRepsChanged;
  final ValueChanged<String>? onDistanceChanged;
  final ValueChanged<String>? onDurationChanged;
  final ValueChanged<bool>? onCompleted;
  final ValueChanged<String>? onSetTypeChanged;
  final ValueChanged<double?>? onRpeChanged;
  final VoidCallback? onDeleteSet;

  const WorkoutSetRow({
    super.key,
    required this.controller,
    required this.setNumber,
    required this.isCompleted,
    required this.layout,
    this.isEven = false,
    this.setType = 'normal',
    this.rpe,
    this.previousWeight,
    this.previousReps,
    this.previousDistance,
    this.previousDuration,
    this.onWeightChanged,
    this.onRepsChanged,
    this.onDistanceChanged,
    this.onDurationChanged,
    this.onCompleted,
    this.onSetTypeChanged,
    this.onRpeChanged,
    this.onDeleteSet,
  });

  String _setLabel() {
    switch (setType) {
      case 'warmup':
        return 'W';
      case 'dropset':
        return 'D';
      case 'failure':
        return 'F';
      default:
        return setNumber.toString();
    }
  }

  Color _setTypeColor(BuildContext context) {
    switch (setType) {
      case 'warmup':
        return AppColors.warning;
      case 'dropset':
        return AppColors.primary;
      case 'failure':
        return AppColors.error;
      default:
        return context.colors.onSurface;
    }
  }

  void _openSetOptionsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.app.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        double? selectedRpe = rpe;
        String selectedType = setType;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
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
                    Text(
                      'Set $setNumber Options',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'Set Type',
                      style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        _TypeChip(
                          label: 'Normal',
                          badge: '$setNumber',
                          color: context.colors.primary,
                          selected: selectedType == 'normal',
                          onTap: () {
                            setModalState(() => selectedType = 'normal');
                            onSetTypeChanged?.call('normal');
                          },
                        ),
                        _TypeChip(
                          label: 'Warm-up',
                          badge: 'W',
                          color: AppColors.warning,
                          selected: selectedType == 'warmup',
                          onTap: () {
                            setModalState(() => selectedType = 'warmup');
                            onSetTypeChanged?.call('warmup');
                          },
                        ),
                        _TypeChip(
                          label: 'Drop Set',
                          badge: 'D',
                          color: AppColors.primary,
                          selected: selectedType == 'dropset',
                          onTap: () {
                            setModalState(() => selectedType = 'dropset');
                            onSetTypeChanged?.call('dropset');
                          },
                        ),
                        _TypeChip(
                          label: 'Failure',
                          badge: 'F',
                          color: AppColors.error,
                          selected: selectedType == 'failure',
                          onTap: () {
                            setModalState(() => selectedType = 'failure');
                            onSetTypeChanged?.call('failure');
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'RPE (Rate of Perceived Exertion)',
                          style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                            color: context.app.textSecondary,
                          ),
                        ),
                        if (selectedRpe != null)
                          TextButton(
                            onPressed: () {
                              setModalState(() => selectedRpe = null);
                              onRpeChanged?.call(null);
                            },
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(10, (idx) {
                          final val = (idx + 1).toDouble();
                          final isSelected = selectedRpe == val;
                          return Padding(
                            padding: EdgeInsets.only(right: 6.w),
                            child: ChoiceChip(
                              label: Text('${idx + 1}'),
                              selected: isSelected,
                              onSelected: (_) {
                                setModalState(() => selectedRpe = val);
                                onRpeChanged?.call(val);
                              },
                            ),
                          );
                        }),
                      ),
                    ),
                    if (onDeleteSet != null) ...[
                      SizedBox(height: 14.h),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: BorderSide(
                              color: AppColors.error.withValues(alpha: 0.4),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            onDeleteSet?.call();
                          },
                          icon: HugeIcon(
                            icon: HugeIcons.strokeRoundedDelete02,
                            size: 16.sp,
                            color: AppColors.error,
                          ),
                          label: const Text('Remove Set'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final typeColor = _setTypeColor(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppColors.success.withValues(alpha: 0.11)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: ExerciseTableRow(
        layout: layout,
        isEven: !isCompleted && isEven,
        builder: (type) {
          switch (type) {
            case ExerciseColumnType.set:
              return InkWell(
                onTap: () => _openSetOptionsSheet(context),
                borderRadius: BorderRadius.circular(6.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 4.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 2.h,
                        ),
                        decoration: setType == 'normal'
                            ? null
                            : BoxDecoration(
                                color: typeColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                        child: Text(
                          _setLabel(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: typeColor,
                          ),
                        ),
                      ),
                      if (rpe != null)
                        Text(
                          'RPE ${rpe! % 1 == 0 ? rpe!.toInt() : rpe}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9.sp,
                            color: context.app.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            case ExerciseColumnType.previous:
              return ExercisePreviousValue(
                weight: previousWeight,
                reps: previousReps,
                distance: previousDistance,
                duration: previousDuration,
              );
            case ExerciseColumnType.weight:
              return AppInputField(
                controller: controller.weightController,
                focusNode: controller.weightFocusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: onWeightChanged,
                showBorder: false,
              );
            case ExerciseColumnType.reps:
              return AppInputField(
                controller: controller.repsController,
                focusNode: controller.repsFocusNode,
                keyboardType: TextInputType.number,
                onChanged: onRepsChanged,
                showBorder: false,
              );
            case ExerciseColumnType.distance:
              return AppInputField(
                controller: controller.distanceController,
                focusNode: controller.distanceFocusNode,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: onDistanceChanged,
                showBorder: false,
              );
            case ExerciseColumnType.duration:
              return AppInputField(
                controller: controller.durationController,
                focusNode: controller.durationFocusNode,
                keyboardType: TextInputType.number,
                onChanged: onDurationChanged,
                showBorder: false,
              );
            case ExerciseColumnType.completed:
              return AppCheckButton(value: isCompleted, onChanged: onCompleted);
            default:
              return const SizedBox.shrink();
          }
        },
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final String badge;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.badge,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.18),
        child: Text(
          badge,
          style: TextStyle(
            color: color,
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}