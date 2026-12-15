import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';

import 'exercise_column.dart';

class ExerciseTableHeader extends StatelessWidget {
  final ExerciseTableLayout layout;

  const ExerciseTableHeader({super.key, required this.layout});

  String _label(ExerciseColumnType type) {
    switch (type) {
      case ExerciseColumnType.set:
        return 'SET';
      case ExerciseColumnType.previous:
        return 'PREVIOUS';
      case ExerciseColumnType.weight:
        return 'KG';
      case ExerciseColumnType.reps:
        return 'REPS';
      case ExerciseColumnType.distance:
        return 'KM';
      case ExerciseColumnType.duration:
        return 'TIME';
      case ExerciseColumnType.completed:
        return '';
      case ExerciseColumnType.spacer:
        return '';
    }
  }

  Alignment _alignmentFor(ExerciseColumnType type) {
    switch (type) {
      case ExerciseColumnType.previous:
        return Alignment.centerLeft;
      default:
        return Alignment.center;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w600,
      fontSize: 11.sp,
      letterSpacing: 0.6,
      color: context.app.textSecondary,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (int i = 0; i < layout.columns.length; i++) ...[
            ExerciseColumn(
              width: layout.columns[i].width,
              flex: layout.columns[i].flex,
              alignment: _alignmentFor(layout.columns[i].type),
              child: layout.columns[i].type == ExerciseColumnType.completed
                  ? Icon(
                      Icons.check,
                      size: 16.sp,
                      color: context.app.textSecondary,
                    )
                  : Text(_label(layout.columns[i].type), style: style),
            ),
            if (i != layout.columns.length - 1) SizedBox(width: 10.w),
          ],
        ],
      ),
    );
  }
}
