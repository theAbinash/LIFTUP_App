import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

class FilterExerciseUsecase {
  List<ExerciseEntity> call(
    List<ExerciseEntity> exercises, {
    String searchQuery = '',
    List<String> equipments = const [],
    List<String> muscles = const [],
    List<int> trackingTypes = const [],
  }) {
    final query = searchQuery.trim().toLowerCase();
    final eqLower = equipments.map((e) => e.toLowerCase()).toSet();
    final muscleLower = muscles.map((m) => m.toLowerCase()).toSet();

    return exercises.where((exercise) {
      final matchesSearch =
          query.isEmpty ||
          exercise.exerciseName.toLowerCase().contains(query);

      final matchesEquipment =
          eqLower.isEmpty ||
          exercise.exerciseEquipments.any(
            (e) => eqLower.contains(e.toLowerCase()),
          );

      final matchesMuscle =
          muscleLower.isEmpty ||
          exercise.exerciseBodyParts.any(
            (m) => muscleLower.contains(m.toLowerCase()),
          );

      final matchesTrackingType =
          trackingTypes.isEmpty ||
          trackingTypes.contains(exercise.exerciseType);

      return matchesSearch &&
          matchesEquipment &&
          matchesMuscle &&
          matchesTrackingType;
    }).toList();
  }
}
