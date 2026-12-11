import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/workout/domain/entities/workout_set_entity.dart';

class WorkoutSetModel extends WorkoutSetEntity {
  final int workoutExerciseId;

  const WorkoutSetModel({
    super.workoutSetId,
    super.syncId,
    super.setId,
    super.setIndex = 1,
    super.actualWeight,
    super.actualReps,
    super.actualDistance,
    super.actualDuration,
    super.setType = 'normal',
    super.rpe,
    super.isCompleted = false,
    super.completedAt,
    super.createdAt,
    super.updatedAt,
    super.deletedAt,
    required this.workoutExerciseId,
  });

  Map<String, dynamic> toMap() {
    final now = DateTime.now().toIso8601String();
    final map = <String, dynamic>{
      'sync_id': syncId ?? UuidGenerator.v4(),
      'wset_we_id': workoutExerciseId,
      'wset_rs_id': setId,
      'wset_set': setIndex,
      'wset_actual_weight': actualWeight,
      'wset_actual_reps': actualReps,
      'wset_actual_duration': actualDuration,
      'wset_actual_distance': actualDistance,
      'wset_set_type': setType,
      'wset_rpe': rpe,
      'wset_is_completed': isCompleted ? 1 : 0,
      'wset_completed_at':
          isCompleted ? (completedAt?.toIso8601String() ?? now) : null,
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      'updated_at': now,
      'deleted_at': deletedAt?.toIso8601String(),
    };
    if (workoutSetId != null) map['wset_id'] = workoutSetId;
    return map;
  }

  factory WorkoutSetModel.fromMap(Map<String, dynamic> map) {
    return WorkoutSetModel(
      workoutSetId: map['wset_id'] as int?,
      syncId: map['sync_id'] as String?,
      workoutExerciseId: (map['wset_we_id'] as int?) ?? 0,
      setId: map['wset_rs_id'] as int?,
      setIndex: (map['wset_set'] as int?) ?? 1,
      actualWeight: (map['wset_actual_weight'] as num?)?.toDouble(),
      actualReps: map['wset_actual_reps'] as int?,
      actualDuration: (map['wset_actual_duration'] as num?)?.toInt(),
      actualDistance: map['wset_actual_distance'] as int?,
      setType: (map['wset_set_type'] as String?) ?? 'normal',
      rpe: (map['wset_rpe'] as num?)?.toDouble(),
      isCompleted: (map['wset_is_completed'] as int? ?? 0) == 1,
      completedAt: map['wset_completed_at'] != null
          ? DateTime.tryParse(map['wset_completed_at'].toString())
          : null,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
      deletedAt: map['deleted_at'] != null
          ? DateTime.tryParse(map['deleted_at'].toString())
          : null,
    );
  }
}
