import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

abstract class ExerciseRepository {
  Future<List<ExerciseEntity>> getExerciseList({bool forceRefresh = false});
  Future<ExerciseEntity> createCustomExercise({
    required String name,
    required List<String> equipments,
    required List<String> primaryMuscles,
    List<String> secondaryMuscles = const [],
    required int trackingType,
    String? instructions,
  });
  Future<void> updateCustomExercise(ExerciseEntity exercise);
}
