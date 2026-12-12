import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/feature/workout/data/datasources/local/routine_local_data_source.dart';
import 'package:liftup/feature/workout/data/models/routine_model.dart';
import 'package:liftup/feature/workout/data/models/routine_exercise_model.dart';
import 'package:liftup/feature/workout/data/models/routine_set_model.dart';
import 'package:liftup/feature/workout/data/models/workout_set_model.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_folder_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_summary_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';

class RoutineRepositoryImpl implements RoutineRepository {

  final RoutineLocalDataSource localDataSource;

  RoutineRepositoryImpl({
    required this.localDataSource,
  });

  @override
  Future<List<RoutineEntity>> getRoutineList({bool forceRefresh = false}) async {
    /* if(forceRefresh){
      final 
    } */

   final userId = await SessionManager.getUserId() ?? 0;

   final localdata = await localDataSource.getRoutineList(userId);

   final routineMap = <int, RoutineEntity>{};
   final exerciseMap = <int, RoutineExerciseEntity>{};

   for (final row in localdata) {

    final routineId = row['routine_id'] as int? ?? 0;
    final workoutId = row['workout_id'] as int? ?? 0;
    final setId = row['set_id'] as int? ?? 0;

    //Add Routine
    routineMap.putIfAbsent(routineId, () {
      return RoutineEntity(
        routineId: routineId,
        routineName: row['routine_name'] ?? '',
        routineCreatedPersonId: row['routine_created_person_id'],
        routineScope: row['routine_scope'],
        folderId: row['routine_folder_id'] as int?,
        routineOrder: (row['routine_order'] as int?) ?? 0,
        routineCreatedDate: row['routine_create_date'] != null && row['routine_create_date'] != ''
            ? DateTime.tryParse(row['routine_create_date'])
            : null,
        workoutList: [],
      );
    });

    //Add Exercise
    if (workoutId != 0 && !exerciseMap.containsKey(workoutId)) {
      final exercise = RoutineExerciseEntity(
        workoutId: workoutId,
        exerciseId: row['exercise_id'] ?? 0,
        exerciseName: row['exercise_name'],
        exerciseNote: row['exercise_note'],
        exerciseRestTime: row['exercise_rest_time'],
        restTimerEnabled: (row['exercise_rest_timer_on'] ?? 0) == 1,
        exerciseType: row['exercise_type_id'] ?? 0,
        exerciseSeqNo: row['exercise_seq_no'] as int?,
        supersetGroup: row['superset_group'] as int?,
        routineID: routineId,
        setValueList: [],
      );

      exerciseMap[workoutId] = exercise;
      routineMap[routineId]?.workoutList?.add(exercise);
    }

    //Add Set
    if (setId != 0) {
      final setEntity = RoutineSetEntity(
        setId: setId,
        setRoutineDetailId: row['set_routine_detail_id'],
        setCount: row['set_count'] ?? 0,
        setWeight: (row['set_weight'] as num?)?.toDouble(),
        setRepsCount: row['set_reps_count'],
        setDistance: row['set_distance'],
        setDuration: row['set_duration'],
        prevRepsCount: row['actual_reps_count'],
        prevSetDistance: row['actual_distance'],
        prevSetDuration: row['actual_duration'],
        prevSetWeight: row['actual_weight'],
      );

      exerciseMap[workoutId]?.setValueList.add(setEntity);
    }

   }
   return routineMap.values.toList();
  }

  @override
  Future<RoutineEntity?> getRoutineDetail(int routineId) async {
    final localData = await localDataSource.getRoutineDetails(routineId);

    if (localData.isEmpty) return null;

    final routineMap = <int, RoutineModel>{};
    final exerciseMap = <int, RoutineExerciseModel>{};

    for (final row in localData) {
      final routineId = row['routine_id'] as int? ?? 0;
      final workoutId = row['workout_id'] as int? ?? 0;
      final setId = row['set_id'] as int? ?? 0;

      routineMap.putIfAbsent(routineId, () {
        return RoutineModel(
          routineId: routineId,
          routineName: row['routine_name'] ?? '',
          routineCreatedPersonId: row['routine_created_person_id'],
          createdPersonName: row['created_person_name'],
          routineScope: row['routine_scope'],
          folderId: row['routine_folder_id'] as int?,
          routineOrder: (row['routine_order'] as int?) ?? 0,
          routineCreatedDate: row['routine_create_date'] != null && row['routine_create_date'] != ''
              ? DateTime.tryParse(row['routine_create_date'])
              : null,
          workoutList: [],
      );
      });

      if (workoutId != 0 && !exerciseMap.containsKey(workoutId)) {
        final exercise = RoutineExerciseModel(
          workoutId: workoutId,
          exerciseId: row['exercise_id'] ?? 0,
          exerciseName: row['exercise_name'],
          exerciseNote: row['exercise_note'],
          exerciseType: row['exercise_type_id'] ?? 0,
          exerciseSeqNo: row['exercise_seq_no'] as int?,
          supersetGroup: row['superset_group'] as int?,
          exerciseRestTime: row['exercise_rest_time'],
          restTimerEnabled: (row['exercise_rest_timer_on'] ?? 0) == 1,
          routineID: routineId,
          setValueList: [],
        );

        exerciseMap[workoutId] = exercise;
        routineMap[routineId]?.workoutList?.add(exercise);
      }

      if (setId != 0) {
        final setEntity = RoutineSetModel(
          setId: setId,
          setRoutineDetailId: row['set_routine_detail_id'],
          setCount: row['set_count'] ?? 0,
          setWeight: (row['set_weight'] as num?)?.toDouble(),
          setRepsCount: row['set_reps_count'],
          setDistance: row['set_distance'],
          setDuration: row['set_duration'],
        );

        exerciseMap[workoutId]?.setValueList.add(setEntity);
      }

    }

    if (routineMap.isEmpty) {
      return null;
    }
    return routineMap.values.first;
  }
  
  @override
  Future<void> saveRoutine(RoutineEntity routine) async {
    final routineModel = RoutineModel(
      routineId: routine.routineId,
      routineName: routine.routineName,
      routineCreatedPersonId: routine.routineCreatedPersonId,
      routineScope: routine.routineScope,
      folderId: routine.folderId,
      routineOrder: routine.routineOrder,
      routineCreatedDate: routine.routineCreatedDate,
    );

    // 1. Save routine header
    final routineId = await localDataSource.saveRoutineHeader(routineModel);

    // 2. Save each workout preserving sequence & superset
    final workouts = routine.workoutList ?? [];
    for (int i = 0; i < workouts.length; i++) {
      final workout = workouts[i];
      final workoutModel = RoutineExerciseModel(
        exerciseId: workout.exerciseId,
        routineID: routineId,
        exerciseSeqNo: i + 1,
        supersetGroup: workout.supersetGroup,
        exerciseRestTime: workout.exerciseRestTime,
        exerciseNote: workout.exerciseNote,
        setValueList: workout.setValueList,
        exerciseType: workout.exerciseType,
        restTimerEnabled: workout.restTimerEnabled,
      );

    final workoutId = await localDataSource.saveRoutineDetail(workoutModel);

      // 3. Save sets for this workout
      for (final setValues in workout.setValueList) {
      final setModel = RoutineSetModel(
        setRoutineDetailId: workoutId,
        setCount: setValues.setCount,
        setWeight: setValues.setWeight,
        setRepsCount: setValues.setRepsCount,
        setDistance: setValues.setDistance,
        setDuration: setValues.setDuration,
      );

    await localDataSource.saveWorkoutSet(setModel);
    }

    }

  }
  
  @override
  Future<void> saveWorkout(WorkoutSessionEntity session) async {
    try {
      await localDataSource.saveUserWorkoutData(session);
    } catch (e) {
      throw Exception("Failed to save user workout data: $e");
    }
  }

  @override
  Future<void> updateRoutine(RoutineEntity routine) async {
    final workouts = routine.workoutList ?? [];
    final routineModel = RoutineModel(
      routineId: routine.routineId,
      routineName: routine.routineName,
      routineCreatedPersonId: routine.routineCreatedPersonId,
      routineScope: routine.routineScope,
      folderId: routine.folderId,
      routineOrder: routine.routineOrder,
      routineCreatedDate: routine.routineCreatedDate,
      workoutList: List.generate(workouts.length, (i) {
        final w = workouts[i];
        return RoutineExerciseModel(
          exerciseId: w.exerciseId,
          routineID: routine.routineId,
          exerciseSeqNo: i + 1,
          supersetGroup: w.supersetGroup,
          exerciseRestTime: w.exerciseRestTime,
          exerciseNote: w.exerciseNote,
          setValueList: w.setValueList,
          exerciseType: w.exerciseType,
          restTimerEnabled: w.restTimerEnabled,
        );
      }),
    );

    await localDataSource.updateRoutine(routineModel);
  }

  @override
  Future<void> softDeleteRoutine(int routineId) async {
    await localDataSource.softDeleteRoutine(routineId);
  }

  @override
  Future<List<RoutineFolderEntity>> getFolders() async {
    final userId = await SessionManager.getUserId() ?? 0;
    return await localDataSource.getFolders(userId);
  }

  @override
  Future<RoutineFolderEntity> createFolder(String name) async {
    final userId = await SessionManager.getUserId() ?? 0;
    return await localDataSource.createFolder(userId, name);
  }

  @override
  Future<void> renameFolder(int folderId, String newName) async {
    await localDataSource.renameFolder(folderId, newName);
  }

  @override
  Future<void> deleteFolder(int folderId) async {
    await localDataSource.deleteFolder(folderId);
  }

  @override
  Future<void> assignRoutineToFolder(int routineId, int? folderId) async {
    await localDataSource.assignRoutineToFolder(routineId, folderId);
  }

  @override
  Future<void> reorderRoutines(List<int> routineIds) async {
    await localDataSource.reorderRoutines(routineIds);
  }

  @override
  Future<WorkoutSessionEntity> startOrResumeWorkoutSession(
    WorkoutSessionEntity session,
  ) async {
    return await localDataSource.startOrResumeWorkoutSession(session);
  }

  @override
  Future<WorkoutSessionEntity?> getUnfinishedWorkoutSession() async {
    final userId = await SessionManager.getUserId() ?? 0;
    return await localDataSource.getUnfinishedWorkoutSession(userId);
  }

  @override
  Future<void> discardActiveWorkoutSession(int workoutSessionId) async {
    await localDataSource.discardActiveWorkoutSession(workoutSessionId);
  }

  @override
  Future<Map<int, Map<int, WorkoutSetModel>>> getLatestPreviousPerformance(
    List<int> exerciseIds,
  ) async {
    final userId = await SessionManager.getUserId() ?? 0;
    return await localDataSource.getLatestPreviousPerformance(
      userId,
      exerciseIds,
    );
  }

  @override
  Future<int> upsertActiveWorkoutSet(
    int workoutExerciseId,
    RoutineSetEntity set,
  ) async {
    return await localDataSource.upsertActiveWorkoutSet(workoutExerciseId, set);
  }

  @override
  Future<void> softDeleteWorkoutSet(int workoutSetId) async {
    await localDataSource.softDeleteWorkoutSet(workoutSetId);
  }

  @override
  Future<int> addExerciseToActiveSession(
    int workoutSessionId,
    RoutineExerciseEntity exercise,
    int orderIndex,
  ) async {
    return await localDataSource.addExerciseToActiveSession(
      workoutSessionId,
      exercise,
      orderIndex,
    );
  }

  @override
  Future<void> swapExerciseInActiveSession(
    int oldWorkoutExerciseId,
    RoutineExerciseEntity newExercise,
    int orderIndex,
    int workoutSessionId,
  ) async {
    await localDataSource.swapExerciseInActiveSession(
      oldWorkoutExerciseId,
      newExercise,
      orderIndex,
      workoutSessionId,
    );
  }

  @override
  Future<void> updateActiveWorkoutExerciseState({
    required int workoutExerciseId,
    bool? isSkipped,
    String? notes,
    int? orderIndex,
  }) async {
    await localDataSource.updateActiveWorkoutExerciseState(
      workoutExerciseId: workoutExerciseId,
      isSkipped: isSkipped,
      notes: notes,
      orderIndex: orderIndex,
    );
  }

  @override
  Future<void> removeExerciseFromActiveSession(int workoutExerciseId) async {
    await localDataSource.removeExerciseFromActiveSession(workoutExerciseId);
  }

  @override
  Future<List<WorkoutPersonalRecord>> detectPersonalRecords(
    WorkoutSessionEntity session,
  ) async {
    final userId = await SessionManager.getUserId() ?? 0;
    return await localDataSource.detectPersonalRecords(userId, session);
  }

  @override
  Future<Map<int, ({List<String> primary, List<String> secondary})>>
  getExerciseMusclesMap(List<int> exerciseIds) async {
    return await localDataSource.getExerciseMusclesMap(exerciseIds);
  }

  @override
  Future<List<RoutineTargetDiffItem>> previewRoutineTargetUpdates(
    int routineId,
    WorkoutSessionEntity session,
  ) async {
    return await localDataSource.previewRoutineTargetUpdates(
      routineId,
      session,
    );
  }

  @override
  Future<void> applyRoutineTargetUpdates(
    int routineId,
    WorkoutSessionEntity session,
  ) async {
    await localDataSource.applyRoutineTargetUpdates(routineId, session);
  }

  @override
  Future<List<({WorkoutSessionEntity session, int exerciseCount})>>
  getWorkoutHistory() async {
    final userId = await SessionManager.getUserId() ?? 0;
    return await localDataSource.getWorkoutHistory(userId);
  }

  @override
  Future<WorkoutSessionEntity?> getWorkoutSessionDetail(
    int workoutSessionId,
  ) async {
    return await localDataSource.getWorkoutSessionDetail(workoutSessionId);
  }

  @override
  Future<WorkoutSessionEntity> updateHistoricalWorkout(
    WorkoutSessionEntity session,
  ) async {
    return await localDataSource.updateHistoricalWorkout(session);
  }

  @override
  Future<void> softDeleteWorkoutSession(int workoutSessionId) async {
    await localDataSource.softDeleteWorkoutSession(workoutSessionId);
  }
}