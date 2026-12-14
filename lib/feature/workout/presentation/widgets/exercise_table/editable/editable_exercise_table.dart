import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/add_set_button.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/exercise_table_header.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/editable/editable_set_row.dart';

class EditableExerciseTable extends StatefulWidget {
  final List<RoutineSetEntity> sets;
  final VoidCallback? onAddSet;
  final ValueChanged<int>? onDeleteSet;
  final RoutineExerciseEntity exercise;

  const EditableExerciseTable({
    super.key,
    required this.sets,
    this.onAddSet,
    this.onDeleteSet,
    required this.exercise,
  });

  @override
  State<EditableExerciseTable> createState() => _EditableExerciseTableState();
}

class _EditableExerciseTableState extends State<EditableExerciseTable> {
  final List<TextEditingController> _weightControllers = [];
  final List<TextEditingController> _repsControllers = [];
  final List<TextEditingController> _distanceControllers = [];
  final List<TextEditingController> _durationControllers = [];

  int _lastKnownLength = 0;
  List<RoutineSetEntity> get _sets => widget.exercise.setValueList;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  @override
  void didUpdateWidget(covariant EditableExerciseTable oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_lastKnownLength != _sets.length ||
        oldWidget.exercise != widget.exercise) {
      _disposeControllers();
      _initializeControllers();
    }
  }

  String _formatWeight(double? w) {
    if (w == null) return '';
    return w % 1 == 0 ? w.toInt().toString() : w.toString();
  }

  void _initializeControllers() {
    for (final set in _sets) {
      _weightControllers.add(
        TextEditingController(text: _formatWeight(set.setWeight)),
      );
      _repsControllers.add(
        TextEditingController(text: set.setRepsCount?.toString() ?? ''),
      );
      _distanceControllers.add(
        TextEditingController(text: set.setDistance?.toString() ?? ''),
      );
      _durationControllers.add(
        TextEditingController(text: set.setDuration?.toString() ?? ''),
      );
    }
    _lastKnownLength = _sets.length;
  }

  void _disposeControllers() {
    for (final c in _weightControllers) {
      c.dispose();
    }
    for (final c in _repsControllers) {
      c.dispose();
    }
    for (final c in _distanceControllers) {
      c.dispose();
    }
    for (final c in _durationControllers) {
      c.dispose();
    }
    _weightControllers.clear();
    _repsControllers.clear();
    _distanceControllers.clear();
    _durationControllers.clear();
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _handleDeleteAt(int index) {
    if (_sets.length <= 1) return;
    HapticFeedback.selectionClick();
    if (widget.onDeleteSet != null) {
      widget.onDeleteSet!(index);
    } else {
      setState(() {
        _sets.removeAt(index);
        for (int i = 0; i < _sets.length; i++) {
          _sets[i].setCount = i + 1;
        }
        _disposeControllers();
        _initializeControllers();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = ExerciseTableLayout.forExerciseType(
      widget.exercise.exerciseType,
      session: false,
    );
    final canDelete = _sets.length > 1;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(right: canDelete ? 34.w : 0),
          child: ExerciseTableHeader(layout: layout),
        ),
        ListView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _sets.length,
          itemBuilder: (context, index) {
            final set = _sets[index];
            final row = EditableSetRow(
              layout: layout,
              isEven: true,
              setNumber: set.setCount,
              weightController: _weightControllers[index],
              repsController: _repsControllers[index],
              distanceController: _distanceControllers[index],
              durationController: _durationControllers[index],
              onWeightChanged: (value) {
                set.setWeight = double.tryParse(value);
              },
              onRepsChanged: (value) {
                set.setRepsCount = int.tryParse(value);
              },
              onDistanceChanged: (value) {
                set.setDistance = int.tryParse(value);
              },
              onDurationChanged: (value) {
                set.setDuration = int.tryParse(value);
              },
              onDeleteSet: canDelete ? () => _handleDeleteAt(index) : null,
            );

            if (!canDelete) return row;

            return Dismissible(
              key: ValueKey('editable_set_${identityHashCode(set)}_$index'),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => _handleDeleteAt(index),
              background: Container(
                color: AppColors.error.withValues(alpha: 0.14),
                alignment: Alignment.centerRight,
                padding: EdgeInsets.only(right: 16.w),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedDelete02,
                  size: 18.sp,
                  color: AppColors.error,
                ),
              ),
              child: row,
            );
          },
        ),
        AddSetButton(onPressed: widget.onAddSet),
      ],
    );
  }
}
