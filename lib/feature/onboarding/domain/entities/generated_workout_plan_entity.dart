import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

class GeneratedExerciseItemEntity {
  final ExerciseEntity exercise;
  final int sets;
  final int reps;
  final int restSeconds;
  final String? notes;

  const GeneratedExerciseItemEntity({
    required this.exercise,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.notes,
  });
}

class GeneratedWorkoutDayEntity {
  final String dayTitle;
  final String focus;
  final List<GeneratedExerciseItemEntity> exercises;

  const GeneratedWorkoutDayEntity({
    required this.dayTitle,
    required this.focus,
    required this.exercises,
  });
}

class GeneratedWorkoutPlanEntity {
  final String programName;
  final String summary;
  final List<GeneratedWorkoutDayEntity> days;

  const GeneratedWorkoutPlanEntity({
    required this.programName,
    required this.summary,
    required this.days,
  });
}
