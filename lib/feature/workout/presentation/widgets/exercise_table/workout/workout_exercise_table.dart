import 'package:flutter/material.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/presentation/controllers/exercise_set_controller_manager.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_table_layout.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/add_set_button.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/comman/exercise_table_header.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise_table/workout/workout_set_row.dart';

class WorkoutExerciseTable extends StatelessWidget {
  final ExerciseTableLayout layout;
  final List<RoutineSetEntity> sets;
  final ExerciseSetControllerManager controllerManager;
  final VoidCallback? onAddSet;
  final ValueChanged<RoutineSetEntity>? onSetToggled;
  final ValueChanged<RoutineSetEntity>? onSetUpdated;
  final ValueChanged<RoutineSetEntity>? onDeleteSet;

  const WorkoutExerciseTable({
    super.key,
    required this.layout,
    required this.sets,
    required this.controllerManager,
    this.onAddSet,
    this.onSetToggled,
    this.onSetUpdated,
    this.onDeleteSet,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [

        ExerciseTableHeader(layout: layout),

        ListView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sets.length,
          itemBuilder: (_, index) {

            final set = sets[index];

            return WorkoutSetRow(
              layout: layout,
              isEven: index.isEven,
              controller: controllerManager.controllerFor(set),
              setNumber: set.setCount,
              setType: set.setType,
              rpe: set.rpe,
              previousWeight: set.prevSetWeight,
              previousReps: set.prevRepsCount,
              previousDistance: set.prevSetDistance,
              previousDuration: set.prevSetDuration,
              isCompleted: set.isCompleted,
              onWeightChanged: (value) {
                set.setWeight = double.tryParse(value);
                onSetUpdated?.call(set);
              },
              onRepsChanged: (value) {
                set.setRepsCount = int.tryParse(value);
                onSetUpdated?.call(set);
              },
              onDistanceChanged: (value) {
                set.setDistance = int.tryParse(value);
                onSetUpdated?.call(set);
              },
              onDurationChanged: (value) {
                set.setDuration = int.tryParse(value);
                onSetUpdated?.call(set);
              },
              onSetTypeChanged: (newType) {
                set.setType = newType;
                onSetUpdated?.call(set);
              },
              onRpeChanged: (newRpe) {
                set.rpe = newRpe;
                onSetUpdated?.call(set);
              },
              onDeleteSet: sets.length > 1
                  ? () => onDeleteSet?.call(set)
                  : null,
              onCompleted: (completed) {
                set.isCompleted = completed;
                set.completedAt = completed ? DateTime.now() : null;
                onSetToggled?.call(set);
              },
            );
          },
        ),

        AddSetButton(
          onPressed: onAddSet,
        ),
      ],
    );
  }
}