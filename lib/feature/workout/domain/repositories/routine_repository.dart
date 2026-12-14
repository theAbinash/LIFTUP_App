import 'package:liftup/feature/workout/data/models/workout_set_model.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_folder_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_summary_entity.dart';

abstract class RoutineRepository {
  Future<List<RoutineEntity>> getRoutineList({bool forceRefresh = false});
  Future<RoutineEntity?> getRoutineDetail(int routineId);
  Future<void> saveRoutine(RoutineEntity routine);
  Future<void> updateRoutine(RoutineEntity routine);
  Future<void> softDeleteRoutine(int routineId);
  Future<void> saveWorkout(WorkoutSessionEntity session);

  // Folders & ordering
  Future<List<RoutineFolderEntity>> getFolders();
  Future<RoutineFolderEntity> createFolder(String name);
  Future<void> renameFolder(int folderId, String newName);
  Future<void> deleteFolder(int folderId);
  Future<void> assignRoutineToFolder(int routineId, int? folderId);
  Future<void> reorderRoutines(List<int> routineIds);

  // Active workout session persistence, recovery & previous performance
  Future<WorkoutSessionEntity> startOrResumeWorkoutSession(
    WorkoutSessionEntity session,
  );
  Future<WorkoutSessionEntity?> getUnfinishedWorkoutSession();
  Future<void> discardActiveWorkoutSession(int workoutSessionId);
  Future<Map<int, Map<int, WorkoutSetModel>>> getLatestPreviousPerformance(
    List<int> exerciseIds,
  );
  Future<int> upsertActiveWorkoutSet(
    int workoutExerciseId,
    RoutineSetEntity set,
  );
  Future<void> softDeleteWorkoutSet(int workoutSetId);
  Future<int> addExerciseToActiveSession(
    int workoutSessionId,
    RoutineExerciseEntity exercise,
    int orderIndex,
  );
  Future<void> swapExerciseInActiveSession(
    int oldWorkoutExerciseId,
    RoutineExerciseEntity newExercise,
    int orderIndex,
    int workoutSessionId,
  );
  Future<void> updateActiveWorkoutExerciseState({
    required int workoutExerciseId,
    bool? isSkipped,
    String? notes,
    int? orderIndex,
  });
  Future<void> removeExerciseFromActiveSession(int workoutExerciseId);

  // Finish Summary: PRs, muscles worked, routine target updates
  Future<List<WorkoutPersonalRecord>> detectPersonalRecords(
    WorkoutSessionEntity session,
  );
  Future<Map<int, ({List<String> primary, List<String> secondary})>>
  getExerciseMusclesMap(List<int> exerciseIds);
  Future<List<RoutineTargetDiffItem>> previewRoutineTargetUpdates(
    int routineId,
    WorkoutSessionEntity session,
  );
  Future<void> applyRoutineTargetUpdates(
    int routineId,
    WorkoutSessionEntity session,
  );

  // Workout History (Overview, Details, Edit & Soft Delete)
  Future<List<({WorkoutSessionEntity session, int exerciseCount})>>
  getWorkoutHistory();
  Future<WorkoutSessionEntity?> getWorkoutSessionDetail(int workoutSessionId);
  Future<WorkoutSessionEntity> updateHistoricalWorkout(
    WorkoutSessionEntity session,
  );
  Future<void> softDeleteWorkoutSession(int workoutSessionId);
}
