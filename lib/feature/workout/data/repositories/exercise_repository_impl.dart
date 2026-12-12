import 'package:liftup/feature/workout/data/datasources/local/exercise_local_data_source.dart';
import 'package:liftup/feature/workout/data/datasources/remote/exercise_remote_data_source.dart';
import 'package:liftup/feature/workout/data/models/exercise_model.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/exercise_repository.dart';

class ExerciseRepositoryImpl implements ExerciseRepository {
  final ExerciseLocalDataSource localDataSource;
  final ExerciseRemoteDataSource remoteDataSource;

  ExerciseRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<List<ExerciseEntity>> getExerciseList({
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      final remoteData = await remoteDataSource.getExerciseList();
      await localDataSource.clearExercises();
      await localDataSource.saveExerciseList(remoteData);
      return await localDataSource.getExerciseList();
    }

    final localData = await localDataSource.getExerciseList();
    if (localData.isNotEmpty) {
      return localData;
    }

    final remoteData = await remoteDataSource.getExerciseList();
    await localDataSource.saveExerciseList(remoteData);
    return await localDataSource.getExerciseList();
  }

  @override
  Future<ExerciseEntity> createCustomExercise({
    required String name,
    required List<String> equipments,
    required List<String> primaryMuscles,
    List<String> secondaryMuscles = const [],
    required int trackingType,
    String? instructions,
  }) async {
    return await localDataSource.createCustomExercise(
      name: name,
      equipments: equipments,
      primaryMuscles: primaryMuscles,
      secondaryMuscles: secondaryMuscles,
      trackingType: trackingType,
      instructions: instructions,
    );
  }

  @override
  Future<void> updateCustomExercise(ExerciseEntity exercise) async {
    await localDataSource.updateCustomExercise(
      ExerciseModel(
        exerciseId: exercise.exerciseId,
        exerciseName: exercise.exerciseName,
        exerciseImageUrl: exercise.exerciseImageUrl,
        exerciseEquipments: exercise.exerciseEquipments,
        exerciseBodyParts: exercise.exerciseBodyParts,
        exerciseType: exercise.exerciseType,
        exerciseMeasurementFlag: exercise.exerciseMeasurementFlag,
        exerciseInstructions: exercise.exerciseInstructions,
        isCustom: exercise.isCustom,
      ),
    );
  }
}
