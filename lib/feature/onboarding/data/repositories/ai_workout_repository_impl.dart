import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/utils/constants.dart';
import 'package:liftup/feature/onboarding/data/services/ai_workout_service.dart';
import 'package:liftup/feature/onboarding/domain/entities/generated_workout_plan_entity.dart';
import 'package:liftup/feature/onboarding/domain/entities/onboarding_profile_entity.dart';
import 'package:liftup/feature/onboarding/domain/repositories/ai_workout_repository.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/exercise_repository.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';

class AiWorkoutRepositoryImpl implements AiWorkoutRepository {
  final AiWorkoutService aiService;
  final ExerciseRepository exerciseRepository;
  final RoutineRepository routineRepository;

  AiWorkoutRepositoryImpl({
    required this.aiService,
    required this.exerciseRepository,
    required this.routineRepository,
  });

  @override
  bool get hasApiKey => aiService.hasApiKey;

  @override
  Future<GeneratedWorkoutPlanEntity> generatePlan(
    OnboardingProfileEntity profile, {
    bool allowOfflineFallback = false,
  }) async {
    final catalog = await exerciseRepository.getExerciseList();
    if (allowOfflineFallback && !aiService.hasApiKey) {
      return aiService.buildOfflineFallbackPlan(
        profile: profile,
        catalog: catalog,
      );
    }
    try {
      return await aiService.generateWorkoutPlan(
        profile: profile,
        catalog: catalog,
      );
    } on AiConfigurationException {
      if (allowOfflineFallback) {
        return aiService.buildOfflineFallbackPlan(
          profile: profile,
          catalog: catalog,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> saveGeneratedPlan(GeneratedWorkoutPlanEntity plan) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    final folder = await routineRepository.createFolder(plan.programName);

    for (int i = 0; i < plan.days.length; i++) {
      final day = plan.days[i];
      final routineExercises = <RoutineExerciseEntity>[];

      for (int j = 0; j < day.exercises.length; j++) {
        final item = day.exercises[j];
        final sets = List.generate(
          item.sets,
          (setIdx) => RoutineSetEntity(
            setCount: setIdx + 1,
            setWeight: 0,
            setRepsCount: item.reps,
          ),
        );

        routineExercises.add(
          RoutineExerciseEntity(
            exerciseId: item.exercise.exerciseId,
            exerciseName: item.exercise.exerciseName,
            exerciseImageUrl: item.exercise.exerciseImageUrl,
            exerciseType: item.exercise.exerciseType,
            exerciseBodyParts: item.exercise.exerciseBodyParts,
            exerciseEquipments: item.exercise.exerciseEquipments,
            exerciseSeqNo: j + 1,
            exerciseRestTime: item.restSeconds,
            restTimerEnabled: true,
            exerciseNote: item.notes,
            setValueList: sets,
          ),
        );
      }

      final routine = RoutineEntity(
        routineId: 0,
        routineName: day.dayTitle,
        routineCreatedPersonId: userId == 0 ? 1 : userId,
        routineScope: Constants.exerciseScopePublic,
        folderId: folder.folderId,
        routineOrder: i + 1,
        routineCreatedDate: DateTime.now(),
        workoutList: routineExercises,
      );

      await routineRepository.saveRoutine(routine);
    }
  }
}
