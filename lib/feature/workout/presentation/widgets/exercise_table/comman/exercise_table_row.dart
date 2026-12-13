import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/exercise_column.dart';

class ExerciseTableRow extends StatelessWidget {
  final ExerciseTableLayout layout;
  final bool isEven;
  final Widget Function(ExerciseColumnType type) builder;

  const ExerciseTableRow({
    super.key,
    required this.layout,
    required this.builder,
    this.isEven = false,
  });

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
    return Container(
      color: isEven ? Colors.transparent : Colors.grey.withValues(alpha: 0.06),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (int i = 0; i < layout.columns.length; i++) ...[
            ExerciseColumn(
              width: layout.columns[i].width,
              flex: layout.columns[i].flex,
              alignment: _alignmentFor(layout.columns[i].type),
              child: builder(layout.columns[i].type),
            ),
            if (i != layout.columns.length - 1) SizedBox(width: 10.w),
          ],
        ],
      ),
    );
  }
}
