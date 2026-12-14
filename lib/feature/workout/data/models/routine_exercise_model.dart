import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';

class RoutineExerciseModel extends RoutineExerciseEntity {
  RoutineExerciseModel({
    required super.exerciseId,
    super.workoutId,
    super.exerciseName,
    super.exerciseImageUrl,
    super.routineID,
    super.routineName,
    required super.setValueList,
    super.exerciseNote,
    required super.exerciseType,
    super.exerciseRestTime,
    super.restTimerEnabled = false,
    super.exerciseSeqNo,
    super.supersetGroup,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'rd_rh_id': routineID,
      'rd_exercise_id': exerciseId,
      'rd_order': exerciseSeqNo ?? 0,
      'rd_superset_group': supersetGroup,
      'rd_rest_timer': exerciseRestTime,
      'rd_notes': exerciseNote,
      'rd_rest_timer_on': restTimerEnabled ? 1 : 0,
      'rd_exercise_type_id': exerciseType,
    };

    if (workoutId != null && workoutId != 0) {
      map['rd_id'] = workoutId;
    }
    return map;
  }

  factory RoutineExerciseModel.fromMap(Map<String, dynamic> map) {
    return RoutineExerciseModel(
      workoutId: map['rd_id'] ?? 0,
      routineID: map['rd_rh_id'] ?? 0,
      exerciseId: map['rd_exercise_id'] ?? 0,
      exerciseSeqNo: map['rd_order'] as int?,
      supersetGroup: map['rd_superset_group'] as int?,
      exerciseRestTime: map['rd_rest_timer'] ?? 0,
      restTimerEnabled: (map['rd_rest_timer_on'] ?? 0) == 1,
      exerciseNote: map['rd_notes'] ?? '',
      exerciseType: map['exercise_type_id'] ?? map['rd_exercise_type_id'] ?? 0,
      setValueList: const [],
    );
  }
}
