import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_section_divider.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_header.dart';

class ExerciseCard extends StatelessWidget {
  final RoutineExerciseEntity exercise;
  final Widget child;
  final VoidCallback onExpand;
  final Widget? trailing;

  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.child,
    required this.onExpand,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: context.app.border.withValues(alpha: isDark ? 0.7 : 0.85),
          width: 0.8,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExerciseHeader(
              title: exercise.exerciseName ?? '',
              imageUrl: exercise.exerciseImageUrl ?? '',
              bodyParts: exercise.exerciseBodyParts,
              equipments: exercise.exerciseEquipments,
              onToggleExpand: onExpand,
              trailing: trailing,
            ),
            const AppSectionDivider(),
            child,
          ],
        ),
      ),
    );
  }
}
