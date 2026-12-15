import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/input_text_field/app_input_field.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/exercise_table_row.dart';

class EditableSetRow extends StatelessWidget {
  final int setNumber;
  final ExerciseTableLayout layout;
  final bool isEven;

  final TextEditingController weightController;
  final TextEditingController repsController;
  final TextEditingController distanceController;
  final TextEditingController durationController;

  final ValueChanged<String>? onWeightChanged;
  final ValueChanged<String>? onRepsChanged;
  final ValueChanged<String>? onDistanceChanged;
  final ValueChanged<String>? onDurationChanged;
  final VoidCallback? onDeleteSet;

  const EditableSetRow({
    super.key,
    required this.setNumber,
    required this.weightController,
    required this.repsController,
    required this.distanceController,
    required this.durationController,
    required this.layout,
    this.isEven = false,
    this.onWeightChanged,
    this.onRepsChanged,
    this.onDistanceChanged,
    this.onDurationChanged,
    this.onDeleteSet,
  });

  Widget _buildNumericCell(
    BuildContext context, {
    required TextEditingController controller,
    required TextInputType keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    final theme = Theme.of(context);
    return Container(
      height: 34.h,
      decoration: BoxDecoration(
        color: context.app.border.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8.r),
      ),
      alignment: Alignment.center,
      child: AppInputField(
        controller: controller,
        keyboardType: keyboardType,
        textAlign: TextAlign.center,
        onChanged: onChanged,
        showBorder: false,
        height: 34.h,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: ExerciseTableRow(
            layout: layout,
            isEven: isEven,
            builder: (type) {
              switch (type) {
                case ExerciseColumnType.set:
                  return Container(
                    width: 26.w,
                    height: 26.w,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.app.border.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      setNumber.toString(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                case ExerciseColumnType.weight:
                  return _buildNumericCell(
                    context,
                    controller: weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: onWeightChanged,
                  );
                case ExerciseColumnType.reps:
                  return _buildNumericCell(
                    context,
                    controller: repsController,
                    keyboardType: TextInputType.number,
                    onChanged: onRepsChanged,
                  );
                case ExerciseColumnType.distance:
                  return _buildNumericCell(
                    context,
                    controller: distanceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: onDistanceChanged,
                  );
                case ExerciseColumnType.duration:
                  return _buildNumericCell(
                    context,
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    onChanged: onDurationChanged,
                  );
                default:
                  return const SizedBox.shrink();
              }
            },
          ),
        ),
      ],
    );
  }
}
