import 'package:equatable/equatable.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

abstract class ExerciseEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadExercises extends ExerciseEvent {}

class RefreshExercise extends ExerciseEvent {}

class FilterExercises extends ExerciseEvent {
  final String searchQuery;
  final List<String> equipments;
  final List<String> muscles;
  final List<int> trackingTypes;

  FilterExercises({
    this.searchQuery = '',
    this.equipments = const [],
    this.muscles = const [],
    this.trackingTypes = const [],
  });

  @override
  List<Object?> get props => [searchQuery, equipments, muscles, trackingTypes];
}

class ToggleSelection extends ExerciseEvent {
  final int exerciseId;
  ToggleSelection(this.exerciseId);

  @override
  List<Object?> get props => [exerciseId];
}

class CreateCustomExerciseEvent extends ExerciseEvent {
  final String name;
  final List<String> equipments;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final int trackingType;
  final String? instructions;

  CreateCustomExerciseEvent({
    required this.name,
    required this.equipments,
    required this.primaryMuscles,
    this.secondaryMuscles = const [],
    required this.trackingType,
    this.instructions,
  });

  @override
  List<Object?> get props => [
    name,
    equipments,
    primaryMuscles,
    secondaryMuscles,
    trackingType,
    instructions,
  ];
}

class UpdateCustomExerciseEvent extends ExerciseEvent {
  final ExerciseEntity exercise;

  UpdateCustomExerciseEvent(this.exercise);

  @override
  List<Object?> get props => [exercise];
}
