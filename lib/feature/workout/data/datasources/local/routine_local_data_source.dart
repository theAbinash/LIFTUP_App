import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/workout/data/models/routine_exercise_model.dart';
import 'package:liftup/feature/workout/data/models/routine_model.dart';
import 'package:liftup/feature/workout/data/models/routine_set_model.dart';
import 'package:liftup/feature/workout/data/models/workout_set_model.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_folder_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_summary_entity.dart';

abstract class RoutineLocalDataSource {
  Future<List<Map<String, dynamic>>> getRoutineList(int userId);
  Future<List<Map<String, dynamic>>> getRoutineDetails(int routineId);
  Future<List<RoutineSetModel>> getWorkoutSets(int workoutId);
  Future<int> saveRoutineHeader(RoutineModel routine);
  Future<int> saveRoutineDetail(RoutineExerciseModel workout);
  Future<int> saveWorkoutSet(RoutineSetModel set);
  Future<void> saveUserWorkoutData(WorkoutSessionEntity session);
  Future<void> updateRoutine(RoutineModel routine);
  Future<void> softDeleteRoutine(int routineId);

  // Routine folders & ordering
  Future<List<RoutineFolderEntity>> getFolders(int userId);
  Future<RoutineFolderEntity> createFolder(int userId, String name);
  Future<void> renameFolder(int folderId, String newName);
  Future<void> deleteFolder(int folderId);
  Future<void> assignRoutineToFolder(int routineId, int? folderId);
  Future<void> reorderRoutines(List<int> routineIds);

  // Individual WorkoutSet record CRUD
  Future<int> insertWorkoutSet(WorkoutSetModel set);
  Future<List<WorkoutSetModel>> getWorkoutSetsForExercise(
    int workoutExerciseId,
  );
  Future<int> updateWorkoutSet(WorkoutSetModel set);
  Future<int> completeWorkoutSet(
    int workoutSetId, {
    bool isCompleted = true,
    double? rpe,
  });
  Future<int> softDeleteWorkoutSet(int workoutSetId);

  // Active workout session persistence, recovery & previous performance
  Future<WorkoutSessionEntity> startOrResumeWorkoutSession(
    WorkoutSessionEntity session,
  );
  Future<WorkoutSessionEntity?> getUnfinishedWorkoutSession(int userId);
  Future<void> discardActiveWorkoutSession(int workoutSessionId);
  Future<Map<int, Map<int, WorkoutSetModel>>> getLatestPreviousPerformance(
    int userId,
    List<int> exerciseIds,
  );
  Future<int> upsertActiveWorkoutSet(
    int workoutExerciseId,
    RoutineSetEntity set,
  );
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
    int userId,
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
  getWorkoutHistory(int userId);
  Future<WorkoutSessionEntity?> getWorkoutSessionDetail(int workoutSessionId);
  Future<WorkoutSessionEntity> updateHistoricalWorkout(
    WorkoutSessionEntity session,
  );
  Future<void> softDeleteWorkoutSession(int workoutSessionId);
}

class RoutineLocalDataSourceImpl implements RoutineLocalDataSource {
  final DBHelper dbHelper;

  RoutineLocalDataSourceImpl({required this.dbHelper});

  Map<String, dynamic> _withInsertAudit(Map<String, dynamic> map) {
    final now = DateTime.now().toIso8601String();
    return {
      ...map,
      'sync_id': map['sync_id'] ?? UuidGenerator.v4(),
      'created_at': map['created_at'] ?? now,
      'updated_at': now,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getRoutineList(int userId) async {
    final db = await dbHelper.database;
    return await db.rawQuery(
      '''
      SELECT * FROM vw_routine_full
      WHERE (routine_created_person_id = ? OR ? = 0)
      ORDER BY routine_order, routine_id, exercise_seq_no, workout_id, set_id;
    ''',
      [userId, userId],
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getRoutineDetails(int routineId) async {
    final db = await dbHelper.database;
    return await db.query(
      'vw_routine_full',
      where: 'routine_id = ?',
      whereArgs: [routineId],
    );
  }

  @override
  Future<List<RoutineSetModel>> getWorkoutSets(int workoutId) async {
    final db = await dbHelper.database;
    final result = await db.query(
      'tb_routine_set',
      where: 'rs_rd_id = ? AND deleted_at IS NULL',
      whereArgs: [workoutId],
      orderBy: 'rs_set ASC, rs_id ASC',
    );
    return result.map((e) => RoutineSetModel.fromMap(e)).toList();
  }

  @override
  Future<int> saveRoutineHeader(RoutineModel routine) async {
    final db = await dbHelper.database;
    return await db.insert(
      'tb_routine_header',
      _withInsertAudit(routine.toMap()),
    );
  }

  @override
  Future<int> saveRoutineDetail(RoutineExerciseModel workout) async {
    final db = await dbHelper.database;
    return await db.insert(
      'tb_routine_detail',
      _withInsertAudit(workout.toMap()),
    );
  }

  @override
  Future<int> saveWorkoutSet(RoutineSetModel set) async {
    final db = await dbHelper.database;
    return await db.insert('tb_routine_set', _withInsertAudit(set.toMap()));
  }

  @override
  Future<void> saveUserWorkoutData(WorkoutSessionEntity session) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      int wsId;
      if (session.workoutSessionId != null) {
        wsId = session.workoutSessionId!;
        await txn.update(
          'tb_workout_session',
          {
            'ws_routine_name': session.routineName,
            'ws_end_time': (session.endTime ?? DateTime.now())
                .toIso8601String(),
            'ws_status': session.isCompleted ? 1 : 0,
            'ws_total_volume': session.totalVolume,
            'ws_total_sets': session.totalSets,
            'ws_total_duration': session.durationMs,
            'ws_notes': session.notes,
            'updated_at': now,
          },
          where: 'ws_id = ? AND deleted_at IS NULL',
          whereArgs: [wsId],
        );
      } else {
        wsId = await txn.insert('tb_workout_session', {
          'sync_id': UuidGenerator.v4(),
          'ws_rh_id': session.routineId > 0 ? session.routineId : null,
          'ws_routine_name': session.routineName,
          'ws_user_id': session.userId,
          'ws_start_time': session.startTime.toIso8601String(),
          'ws_end_time': session.endTime?.toIso8601String(),
          'ws_status': session.isCompleted ? 1 : 0,
          'ws_total_volume': session.totalVolume,
          'ws_total_sets': session.totalSets,
          'ws_total_duration': session.durationMs,
          'ws_notes': session.notes,
          'timestamp': now,
          'created_at': now,
          'updated_at': now,
        });
      }

      for (int i = 0; i < session.exerciseList.length; i++) {
        final ex = session.exerciseList[i];

        int weId;
        if (ex.workoutExerciseId != null) {
          weId = ex.workoutExerciseId!;
          await txn.update(
            'tb_workout_exercise',
            {
              'we_exercise_id': ex.exerciseId,
              'we_order': i + 1,
              'we_notes': ex.exerciseNote,
              'we_is_skipped': ex.isSkipped ? 1 : 0,
              'we_superset_group': ex.supersetGroup,
              'updated_at': now,
            },
            where: 'we_id = ? AND deleted_at IS NULL',
            whereArgs: [weId],
          );
        } else {
          weId = await txn.insert('tb_workout_exercise', {
            'sync_id': UuidGenerator.v4(),
            'we_ws_id': wsId,
            'we_exercise_id': ex.exerciseId,
            'we_order': ex.exerciseSeqNo ?? (i + 1),
            'we_notes': ex.exerciseNote,
            'we_is_skipped': ex.isSkipped ? 1 : 0,
            'we_superset_group': ex.supersetGroup,
            'timestamp': now,
            'created_at': now,
            'updated_at': now,
          });
          ex.workoutExerciseId = weId;
        }

        for (int j = 0; j < ex.setValueList.length; j++) {
          final set = ex.setValueList[j];
          final setIndex = set.setCount > 0 ? set.setCount : (j + 1);
          final completedAt = set.isCompleted
              ? (set.completedAt?.toIso8601String() ?? now)
              : null;

          if (set.workoutSetId != null) {
            await txn.update(
              'tb_workout_set',
              {
                'wset_set': setIndex,
                'wset_actual_reps': set.setRepsCount,
                'wset_actual_weight': set.setWeight,
                'wset_actual_duration': set.setDuration,
                'wset_actual_distance': set.setDistance,
                'wset_set_type': set.setType,
                'wset_rpe': set.rpe,
                'wset_is_completed': set.isCompleted ? 1 : 0,
                'wset_completed_at': completedAt,
                'updated_at': now,
              },
              where: 'wset_id = ? AND deleted_at IS NULL',
              whereArgs: [set.workoutSetId],
            );
          } else {
            final newSetId = await txn.insert('tb_workout_set', {
              'sync_id': UuidGenerator.v4(),
              'wset_we_id': weId,
              'wset_rs_id': (set.setId != null && set.setId! > 0)
                  ? set.setId
                  : null,
              'wset_set': setIndex,
              'wset_actual_reps': set.setRepsCount,
              'wset_actual_weight': set.setWeight,
              'wset_actual_duration': set.setDuration,
              'wset_actual_distance': set.setDistance,
              'wset_set_type': set.setType,
              'wset_rpe': set.rpe,
              'wset_is_completed': set.isCompleted ? 1 : 0,
              'wset_completed_at': completedAt,
              'timestamp': now,
              'created_at': now,
              'updated_at': now,
            });
            set.workoutSetId = newSetId;
          }
        }
      }
    });
  }

  @override
  Future<void> updateRoutine(RoutineModel routine) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // 1. Update header in place (keeps routineId stable)
      await txn.update(
        'tb_routine_header',
        {...routine.toMap(), 'updated_at': now},
        where: 'rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routine.routineId],
      );

      // 2. Soft-delete existing active detail + set rows
      final existingDetails = await txn.query(
        'tb_routine_detail',
        columns: ['rd_id'],
        where: 'rd_rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routine.routineId],
      );
      final existingDetailIds = existingDetails
          .map((r) => r['rd_id'] as int)
          .toList();

      if (existingDetailIds.isNotEmpty) {
        final placeholders = List.filled(
          existingDetailIds.length,
          '?',
        ).join(',');

        await txn.update(
          'tb_routine_set',
          {'deleted_at': now, 'updated_at': now},
          where: 'rs_rd_id IN ($placeholders) AND deleted_at IS NULL',
          whereArgs: existingDetailIds,
        );

        await txn.update(
          'tb_routine_detail',
          {'deleted_at': now, 'updated_at': now},
          where: 'rd_rh_id = ? AND deleted_at IS NULL',
          whereArgs: [routine.routineId],
        );
      }

      // 3. Re-insert current exercises + sets fresh preserving order & superset
      final workouts = routine.workoutList ?? [];
      for (int i = 0; i < workouts.length; i++) {
        final workout = workouts[i];
        final workoutModel = RoutineExerciseModel(
          exerciseId: workout.exerciseId,
          routineID: routine.routineId,
          exerciseSeqNo: i + 1,
          supersetGroup: workout.supersetGroup,
          exerciseRestTime: workout.exerciseRestTime,
          exerciseNote: workout.exerciseNote,
          setValueList: workout.setValueList,
          restTimerEnabled: workout.restTimerEnabled,
          exerciseType: workout.exerciseType,
        );

        final workoutId = await txn.insert(
          'tb_routine_detail',
          _withInsertAudit(workoutModel.toMap()),
        );

        for (final setValues in workout.setValueList) {
          final setModel = RoutineSetModel(
            setRoutineDetailId: workoutId,
            setCount: setValues.setCount,
            setWeight: setValues.setWeight,
            setRepsCount: setValues.setRepsCount,
            setDistance: setValues.setDistance,
            setDuration: setValues.setDuration,
          );

          await txn.insert(
            'tb_routine_set',
            _withInsertAudit(setModel.toMap()),
          );
        }
      }
    });
  }

  @override
  Future<void> softDeleteRoutine(int routineId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final details = await txn.query(
        'tb_routine_detail',
        columns: ['rd_id'],
        where: 'rd_rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routineId],
      );
      final detailIds = details.map((r) => r['rd_id'] as int).toList();

      if (detailIds.isNotEmpty) {
        final placeholders = List.filled(detailIds.length, '?').join(',');
        await txn.update(
          'tb_routine_set',
          {'deleted_at': now, 'updated_at': now},
          where: 'rs_rd_id IN ($placeholders) AND deleted_at IS NULL',
          whereArgs: detailIds,
        );
      }

      await txn.update(
        'tb_routine_detail',
        {'deleted_at': now, 'updated_at': now},
        where: 'rd_rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routineId],
      );

      await txn.update(
        'tb_routine_header',
        {'deleted_at': now, 'updated_at': now},
        where: 'rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routineId],
      );
    });
  }

  @override
  Future<List<RoutineFolderEntity>> getFolders(int userId) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'tb_routine_folder',
      where: 'rf_user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'rf_order ASC, rf_id ASC',
    );
    return rows
        .map(
          (r) => RoutineFolderEntity(
            folderId: r['rf_id'] as int,
            name: (r['rf_name'] as String?) ?? '',
            userId: (r['rf_user_id'] as int?) ?? userId,
            order: (r['rf_order'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  @override
  Future<RoutineFolderEntity> createFolder(int userId, String name) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    final maxOrderRow = await db.rawQuery(
      'SELECT COALESCE(MAX(rf_order), 0) AS max_order FROM tb_routine_folder WHERE rf_user_id = ? AND deleted_at IS NULL',
      [userId],
    );
    final nextOrder = ((maxOrderRow.first['max_order'] as int?) ?? 0) + 1;
    final id = await db.insert('tb_routine_folder', {
      'sync_id': UuidGenerator.v4(),
      'rf_name': name.trim(),
      'rf_user_id': userId,
      'rf_order': nextOrder,
      'created_at': now,
      'updated_at': now,
    });
    return RoutineFolderEntity(
      folderId: id,
      name: name.trim(),
      userId: userId,
      order: nextOrder,
    );
  }

  @override
  Future<void> renameFolder(int folderId, String newName) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'tb_routine_folder',
      {'rf_name': newName.trim(), 'updated_at': now},
      where: 'rf_id = ? AND deleted_at IS NULL',
      whereArgs: [folderId],
    );
  }

  @override
  Future<void> deleteFolder(int folderId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'tb_routine_header',
        {'rh_folder_id': null, 'updated_at': now},
        where: 'rh_folder_id = ? AND deleted_at IS NULL',
        whereArgs: [folderId],
      );
      await txn.update(
        'tb_routine_folder',
        {'deleted_at': now, 'updated_at': now},
        where: 'rf_id = ? AND deleted_at IS NULL',
        whereArgs: [folderId],
      );
    });
  }

  @override
  Future<void> assignRoutineToFolder(int routineId, int? folderId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'tb_routine_header',
      {'rh_folder_id': folderId, 'updated_at': now},
      where: 'rh_id = ? AND deleted_at IS NULL',
      whereArgs: [routineId],
    );
  }

  @override
  Future<void> reorderRoutines(List<int> routineIds) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (int i = 0; i < routineIds.length; i++) {
        await txn.update(
          'tb_routine_header',
          {'rh_order': i + 1, 'updated_at': now},
          where: 'rh_id = ? AND deleted_at IS NULL',
          whereArgs: [routineIds[i]],
        );
      }
    });
  }

  @override
  Future<int> insertWorkoutSet(WorkoutSetModel set) async {
    final db = await dbHelper.database;
    return await db.insert('tb_workout_set', set.toMap());
  }

  @override
  Future<List<WorkoutSetModel>> getWorkoutSetsForExercise(
    int workoutExerciseId,
  ) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'tb_workout_set',
      where: 'wset_we_id = ? AND deleted_at IS NULL',
      whereArgs: [workoutExerciseId],
      orderBy: 'wset_set ASC, wset_id ASC',
    );
    return rows.map(WorkoutSetModel.fromMap).toList();
  }

  @override
  Future<int> updateWorkoutSet(WorkoutSetModel set) async {
    if (set.workoutSetId == null) {
      throw ArgumentError('workoutSetId is required for updateWorkoutSet.');
    }
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_workout_set',
      {
        'wset_set': set.setIndex,
        'wset_actual_weight': set.actualWeight,
        'wset_actual_reps': set.actualReps,
        'wset_actual_duration': set.actualDuration,
        'wset_actual_distance': set.actualDistance,
        'wset_set_type': set.setType,
        'wset_rpe': set.rpe,
        'wset_is_completed': set.isCompleted ? 1 : 0,
        'wset_completed_at': set.isCompleted
            ? (set.completedAt?.toIso8601String() ?? now)
            : null,
        'updated_at': now,
      },
      where: 'wset_id = ? AND deleted_at IS NULL',
      whereArgs: [set.workoutSetId],
    );
  }

  @override
  Future<int> completeWorkoutSet(
    int workoutSetId, {
    bool isCompleted = true,
    double? rpe,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_workout_set',
      {
        'wset_is_completed': isCompleted ? 1 : 0,
        'wset_completed_at': isCompleted ? now : null,
        if (rpe != null) 'wset_rpe': rpe,
        'updated_at': now,
      },
      where: 'wset_id = ? AND deleted_at IS NULL',
      whereArgs: [workoutSetId],
    );
  }

  @override
  Future<int> softDeleteWorkoutSet(int workoutSetId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_workout_set',
      {'deleted_at': now, 'updated_at': now},
      where: 'wset_id = ? AND deleted_at IS NULL',
      whereArgs: [workoutSetId],
    );
  }

  @override
  Future<WorkoutSessionEntity> startOrResumeWorkoutSession(
    WorkoutSessionEntity session,
  ) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    if (session.workoutSessionId != null) {
      final existing = await db.query(
        'tb_workout_session',
        columns: ['ws_id'],
        where: 'ws_id = ? AND deleted_at IS NULL',
        whereArgs: [session.workoutSessionId],
      );
      if (existing.isNotEmpty) {
        return session;
      }
    }

    late int wsId;
    await db.transaction((txn) async {
      wsId = await txn.insert('tb_workout_session', {
        'sync_id': UuidGenerator.v4(),
        'ws_rh_id': session.routineId > 0 ? session.routineId : null,
        'ws_routine_name': session.routineName,
        'ws_user_id': session.userId,
        'ws_start_time': session.startTime.toIso8601String(),
        'ws_end_time': null,
        'ws_status': 0,
        'ws_total_volume': session.totalVolume,
        'ws_total_sets': session.totalSets,
        'ws_total_duration': session.durationMs,
        'ws_notes': session.notes,
        'ws_paused_ms': 0,
        'ws_is_paused': 0,
        'timestamp': now,
        'created_at': now,
        'updated_at': now,
      });

      for (int i = 0; i < session.exerciseList.length; i++) {
        final ex = session.exerciseList[i];
        final weId = await txn.insert('tb_workout_exercise', {
          'sync_id': UuidGenerator.v4(),
          'we_ws_id': wsId,
          'we_exercise_id': ex.exerciseId,
          'we_order': ex.exerciseSeqNo ?? (i + 1),
          'we_notes': ex.exerciseNote,
          'we_is_skipped': ex.isSkipped ? 1 : 0,
          'we_superset_group': ex.supersetGroup,
          'timestamp': now,
          'created_at': now,
          'updated_at': now,
        });
        ex.workoutExerciseId = weId;

        for (int j = 0; j < ex.setValueList.length; j++) {
          final set = ex.setValueList[j];
          final wsetId = await txn.insert('tb_workout_set', {
            'sync_id': UuidGenerator.v4(),
            'wset_we_id': weId,
            'wset_rs_id': (set.setId != null && set.setId! > 0)
                ? set.setId
                : null,
            'wset_set': set.setCount > 0 ? set.setCount : (j + 1),
            'wset_actual_reps': set.setRepsCount,
            'wset_actual_weight': set.setWeight,
            'wset_actual_duration': set.setDuration,
            'wset_actual_distance': set.setDistance,
            'wset_set_type': set.setType,
            'wset_rpe': set.rpe,
            'wset_is_completed': set.isCompleted ? 1 : 0,
            'wset_completed_at': set.isCompleted
                ? (set.completedAt?.toIso8601String() ?? now)
                : null,
            'timestamp': now,
            'created_at': now,
            'updated_at': now,
          });
          set.workoutSetId = wsetId;
        }
      }
    });

    return WorkoutSessionEntity(
      workoutSessionId: wsId,
      routineId: session.routineId,
      routineName: session.routineName,
      userId: session.userId,
      startTime: session.startTime,
      endTime: session.endTime,
      notes: session.notes,
      totalSets: session.totalSets,
      totalVolume: session.totalVolume,
      durationMs: session.durationMs,
      exerciseList: session.exerciseList,
      isCompleted: false,
      elapsedMilliseconds: session.elapsedMilliseconds,
    );
  }

  @override
  Future<WorkoutSessionEntity?> getUnfinishedWorkoutSession(int userId) async {
    final db = await dbHelper.database;
    final sessionRows = await db.query(
      'tb_workout_session',
      where: 'ws_user_id = ? AND ws_status = 0 AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'ws_id DESC',
      limit: 1,
    );
    if (sessionRows.isEmpty) return null;

    final sRow = sessionRows.first;
    final wsId = sRow['ws_id'] as int;
    final routineId = sRow['ws_rh_id'] as int?;

    final exerciseRows = await db.rawQuery(
      '''
      SELECT
        we.*,
        e.exercise_name,
        e.exercise_etm_id AS exercise_type_id,
        e.exercise_image_url,
        (
          SELECT GROUP_CONCAT(em.em_muscle_name, ', ')
          FROM tb_exercise_muscle em
          WHERE em.em_exercise_id = e.exercise_id AND em.deleted_at IS NULL
        ) AS muscle_names
      FROM tb_workout_exercise we
      LEFT JOIN tb_exercise_mtr e ON e.exercise_id = we.we_exercise_id
      WHERE we.we_ws_id = ? AND we.deleted_at IS NULL
      ORDER BY we.we_order ASC, we.we_id ASC
      ''',
      [wsId],
    );

    // Fetch routine detail rest times if linked to a routine
    final restByExerciseId = <int, Map<String, dynamic>>{};
    if (routineId != null && routineId > 0) {
      final rdRows = await db.query(
        'tb_routine_detail',
        columns: ['rd_exercise_id', 'rd_rest_timer', 'rd_rest_timer_on'],
        where: 'rd_rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routineId],
      );
      for (final rd in rdRows) {
        final exId = rd['rd_exercise_id'] as int?;
        if (exId != null) restByExerciseId[exId] = rd;
      }
    }

    final exerciseIds = exerciseRows
        .map((r) => r['we_exercise_id'] as int? ?? 0)
        .where((id) => id > 0)
        .toSet()
        .toList();
    final prevMap = await getLatestPreviousPerformance(userId, exerciseIds);

    final exercises = <RoutineExerciseEntity>[];
    for (final exRow in exerciseRows) {
      final weId = exRow['we_id'] as int;
      final exId = exRow['we_exercise_id'] as int? ?? 0;

      final setRows = await db.query(
        'tb_workout_set',
        where: 'wset_we_id = ? AND deleted_at IS NULL',
        whereArgs: [weId],
        orderBy: 'wset_set ASC, wset_id ASC',
      );

      final prevForEx = prevMap[exId] ?? const {};
      final sets = <RoutineSetEntity>[];
      for (int j = 0; j < setRows.length; j++) {
        final sr = setRows[j];
        final setCount = (sr['wset_set'] as int?) ?? (j + 1);
        final prev = prevForEx[setCount];
        sets.add(
          RoutineSetEntity(
            workoutSetId: sr['wset_id'] as int?,
            setId: sr['wset_rs_id'] as int?,
            setCount: setCount,
            setWeight: (sr['wset_actual_weight'] as num?)?.toDouble(),
            setRepsCount: sr['wset_actual_reps'] as int?,
            setDuration: (sr['wset_actual_duration'] as num?)?.toInt(),
            setDistance: sr['wset_actual_distance'] as int?,
            prevSetWeight: prev?.actualWeight,
            prevRepsCount: prev?.actualReps,
            prevSetDuration: prev?.actualDuration?.toInt(),
            prevSetDistance: prev?.actualDistance,
            setType: (sr['wset_set_type'] as String?) ?? 'normal',
            rpe: (sr['wset_rpe'] as num?)?.toDouble(),
            isCompleted: (sr['wset_is_completed'] as int? ?? 0) == 1,
            completedAt: sr['wset_completed_at'] != null
                ? DateTime.tryParse(sr['wset_completed_at'] as String)
                : null,
          ),
        );
      }

      final rdInfo = restByExerciseId[exId];
      final musclesRaw = (exRow['muscle_names'] as String?) ?? '';
      exercises.add(
        RoutineExerciseEntity(
          workoutExerciseId: weId,
          exerciseId: exId,
          exerciseName: exRow['exercise_name'] as String?,
          exerciseImageUrl: exRow['exercise_image_url'] as String?,
          routineID: routineId,
          routineName: sRow['ws_routine_name'] as String?,
          exerciseSeqNo: exRow['we_order'] as int?,
          supersetGroup: exRow['we_superset_group'] as int?,
          isSkipped: (exRow['we_is_skipped'] as int? ?? 0) == 1,
          exerciseNote: exRow['we_notes'] as String?,
          exerciseRestTime: (rdInfo?['rd_rest_timer'] as int?) ?? 90,
          restTimerEnabled: (rdInfo?['rd_rest_timer_on'] as int? ?? 1) == 1,
          exerciseType: (exRow['exercise_type_id'] as int?) ?? 1,
          exerciseBodyParts: musclesRaw.isEmpty
              ? const []
              : musclesRaw.split(', ').where((e) => e.isNotEmpty).toList(),
          setValueList: sets,
        ),
      );
    }

    final startTime =
        DateTime.tryParse(sRow['ws_start_time'] as String? ?? '') ??
        DateTime.now();
    final elapsedMs = DateTime.now().difference(startTime).inMilliseconds;

    return WorkoutSessionEntity(
      workoutSessionId: wsId,
      routineId: routineId ?? 0,
      routineName: (sRow['ws_routine_name'] as String?) ?? 'Workout',
      userId: userId,
      startTime: startTime,
      notes: sRow['ws_notes'] as String?,
      totalSets: (sRow['ws_total_sets'] as int?) ?? 0,
      totalVolume: (sRow['ws_total_volume'] as num?)?.toDouble() ?? 0.0,
      durationMs: (sRow['ws_total_duration'] as num?)?.toInt() ?? 0,
      exerciseList: exercises,
      isCompleted: false,
      elapsedMilliseconds: elapsedMs > 0 ? elapsedMs : 0,
    );
  }

  @override
  Future<void> discardActiveWorkoutSession(int workoutSessionId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      final weRows = await txn.query(
        'tb_workout_exercise',
        columns: ['we_id'],
        where: 'we_ws_id = ? AND deleted_at IS NULL',
        whereArgs: [workoutSessionId],
      );
      final weIds = weRows.map((r) => r['we_id'] as int).toList();
      if (weIds.isNotEmpty) {
        final placeholders = List.filled(weIds.length, '?').join(',');
        await txn.update(
          'tb_workout_set',
          {'deleted_at': now, 'updated_at': now},
          where: 'wset_we_id IN ($placeholders) AND deleted_at IS NULL',
          whereArgs: weIds,
        );
      }
      await txn.update(
        'tb_workout_exercise',
        {'deleted_at': now, 'updated_at': now},
        where: 'we_ws_id = ? AND deleted_at IS NULL',
        whereArgs: [workoutSessionId],
      );
      await txn.update(
        'tb_workout_session',
        {'deleted_at': now, 'updated_at': now},
        where: 'ws_id = ? AND deleted_at IS NULL',
        whereArgs: [workoutSessionId],
      );
    });
  }

  @override
  Future<Map<int, Map<int, WorkoutSetModel>>> getLatestPreviousPerformance(
    int userId,
    List<int> exerciseIds,
  ) async {
    final uniqueIds = exerciseIds.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) return {};

    final db = await dbHelper.database;
    final placeholders = List.filled(uniqueIds.length, '?').join(',');

    final latestRows = await db.rawQuery(
      '''
      SELECT we.we_exercise_id AS exercise_id, MAX(ws.ws_id) AS latest_ws_id
      FROM tb_workout_exercise we
      INNER JOIN tb_workout_session ws ON ws.ws_id = we.we_ws_id
      INNER JOIN tb_workout_set wset ON wset.wset_we_id = we.we_id
      WHERE ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
        AND we.deleted_at IS NULL
        AND wset.deleted_at IS NULL
        AND wset.wset_is_completed = 1
        AND we.we_exercise_id IN ($placeholders)
      GROUP BY we.we_exercise_id
      ''',
      [userId, ...uniqueIds],
    );

    if (latestRows.isEmpty) return {};

    final latestByEx = <int, int>{};
    for (final row in latestRows) {
      final exId = row['exercise_id'] as int?;
      final wsId = row['latest_ws_id'] as int?;
      if (exId != null && wsId != null) {
        latestByEx[exId] = wsId;
      }
    }
    if (latestByEx.isEmpty) return {};

    final wsIds = latestByEx.values.toSet().toList();
    final wsPlaceholders = List.filled(wsIds.length, '?').join(',');
    final setRows = await db.rawQuery(
      '''
      SELECT we.we_exercise_id AS exercise_id, we.we_ws_id AS ws_id, wset.*
      FROM tb_workout_set wset
      INNER JOIN tb_workout_exercise we ON we.we_id = wset.wset_we_id
      WHERE we.we_ws_id IN ($wsPlaceholders)
        AND we.we_exercise_id IN ($placeholders)
        AND we.deleted_at IS NULL
        AND wset.deleted_at IS NULL
        AND wset.wset_is_completed = 1
      ORDER BY wset.wset_set ASC, wset.wset_id ASC
      ''',
      [...wsIds, ...uniqueIds],
    );

    final result = <int, Map<int, WorkoutSetModel>>{};
    for (final row in setRows) {
      final exId = row['exercise_id'] as int?;
      final wsId = row['ws_id'] as int?;
      if (exId == null || wsId == null || latestByEx[exId] != wsId) continue;

      final model = WorkoutSetModel.fromMap(row);
      result.putIfAbsent(exId, () => {});
      result[exId]![model.setIndex] = model;
    }
    return result;
  }

  @override
  Future<int> upsertActiveWorkoutSet(
    int workoutExerciseId,
    RoutineSetEntity set,
  ) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    final completedAt = set.isCompleted
        ? (set.completedAt?.toIso8601String() ?? now)
        : null;

    if (set.workoutSetId != null) {
      await db.update(
        'tb_workout_set',
        {
          'wset_set': set.setCount,
          'wset_actual_reps': set.setRepsCount,
          'wset_actual_weight': set.setWeight,
          'wset_actual_duration': set.setDuration,
          'wset_actual_distance': set.setDistance,
          'wset_set_type': set.setType,
          'wset_rpe': set.rpe,
          'wset_is_completed': set.isCompleted ? 1 : 0,
          'wset_completed_at': completedAt,
          'updated_at': now,
        },
        where: 'wset_id = ? AND deleted_at IS NULL',
        whereArgs: [set.workoutSetId],
      );
      return set.workoutSetId!;
    } else {
      final newId = await db.insert('tb_workout_set', {
        'sync_id': UuidGenerator.v4(),
        'wset_we_id': workoutExerciseId,
        'wset_rs_id': set.setId,
        'wset_set': set.setCount,
        'wset_actual_reps': set.setRepsCount,
        'wset_actual_weight': set.setWeight,
        'wset_actual_duration': set.setDuration,
        'wset_actual_distance': set.setDistance,
        'wset_set_type': set.setType,
        'wset_rpe': set.rpe,
        'wset_is_completed': set.isCompleted ? 1 : 0,
        'wset_completed_at': completedAt,
        'timestamp': now,
        'created_at': now,
        'updated_at': now,
      });
      set.workoutSetId = newId;
      return newId;
    }
  }

  @override
  Future<int> addExerciseToActiveSession(
    int workoutSessionId,
    RoutineExerciseEntity exercise,
    int orderIndex,
  ) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    late int weId;
    await db.transaction((txn) async {
      weId = await txn.insert('tb_workout_exercise', {
        'sync_id': UuidGenerator.v4(),
        'we_ws_id': workoutSessionId,
        'we_exercise_id': exercise.exerciseId,
        'we_order': orderIndex,
        'we_notes': exercise.exerciseNote,
        'we_is_skipped': exercise.isSkipped ? 1 : 0,
        'we_superset_group': exercise.supersetGroup,
        'timestamp': now,
        'created_at': now,
        'updated_at': now,
      });
      exercise.workoutExerciseId = weId;

      for (int j = 0; j < exercise.setValueList.length; j++) {
        final set = exercise.setValueList[j];
        final wsetId = await txn.insert('tb_workout_set', {
          'sync_id': UuidGenerator.v4(),
          'wset_we_id': weId,
          'wset_rs_id': (set.setId != null && set.setId! > 0)
              ? set.setId
              : null,
          'wset_set': set.setCount > 0 ? set.setCount : (j + 1),
          'wset_actual_reps': set.setRepsCount,
          'wset_actual_weight': set.setWeight,
          'wset_actual_duration': set.setDuration,
          'wset_actual_distance': set.setDistance,
          'wset_set_type': set.setType,
          'wset_rpe': set.rpe,
          'wset_is_completed': set.isCompleted ? 1 : 0,
          'wset_completed_at': set.isCompleted
              ? (set.completedAt?.toIso8601String() ?? now)
              : null,
          'timestamp': now,
          'created_at': now,
          'updated_at': now,
        });
        set.workoutSetId = wsetId;
      }
    });
    return weId;
  }

  @override
  Future<void> swapExerciseInActiveSession(
    int oldWorkoutExerciseId,
    RoutineExerciseEntity newExercise,
    int orderIndex,
    int workoutSessionId,
  ) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'tb_workout_set',
        {'deleted_at': now, 'updated_at': now},
        where: 'wset_we_id = ? AND deleted_at IS NULL',
        whereArgs: [oldWorkoutExerciseId],
      );
      await txn.update(
        'tb_workout_exercise',
        {'deleted_at': now, 'updated_at': now},
        where: 'we_id = ? AND deleted_at IS NULL',
        whereArgs: [oldWorkoutExerciseId],
      );

      final weId = await txn.insert('tb_workout_exercise', {
        'sync_id': UuidGenerator.v4(),
        'we_ws_id': workoutSessionId,
        'we_exercise_id': newExercise.exerciseId,
        'we_order': orderIndex,
        'we_notes': newExercise.exerciseNote,
        'we_is_skipped': 0,
        'we_superset_group': newExercise.supersetGroup,
        'timestamp': now,
        'created_at': now,
        'updated_at': now,
      });
      newExercise.workoutExerciseId = weId;

      for (int j = 0; j < newExercise.setValueList.length; j++) {
        final set = newExercise.setValueList[j];
        final wsetId = await txn.insert('tb_workout_set', {
          'sync_id': UuidGenerator.v4(),
          'wset_we_id': weId,
          'wset_rs_id': (set.setId != null && set.setId! > 0)
              ? set.setId
              : null,
          'wset_set': set.setCount > 0 ? set.setCount : (j + 1),
          'wset_actual_reps': set.setRepsCount,
          'wset_actual_weight': set.setWeight,
          'wset_actual_duration': set.setDuration,
          'wset_actual_distance': set.setDistance,
          'wset_set_type': set.setType,
          'wset_rpe': set.rpe,
          'wset_is_completed': set.isCompleted ? 1 : 0,
          'wset_completed_at': set.isCompleted
              ? (set.completedAt?.toIso8601String() ?? now)
              : null,
          'timestamp': now,
          'created_at': now,
          'updated_at': now,
        });
        set.workoutSetId = wsetId;
      }
    });
  }

  @override
  Future<void> updateActiveWorkoutExerciseState({
    required int workoutExerciseId,
    bool? isSkipped,
    String? notes,
    int? orderIndex,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'tb_workout_exercise',
      {
        if (isSkipped != null) 'we_is_skipped': isSkipped ? 1 : 0,
        if (notes != null) 'we_notes': notes,
        if (orderIndex != null) 'we_order': orderIndex,
        'updated_at': now,
      },
      where: 'we_id = ? AND deleted_at IS NULL',
      whereArgs: [workoutExerciseId],
    );
  }

  @override
  Future<void> removeExerciseFromActiveSession(int workoutExerciseId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'tb_workout_set',
        {'deleted_at': now, 'updated_at': now},
        where: 'wset_we_id = ? AND deleted_at IS NULL',
        whereArgs: [workoutExerciseId],
      );
      await txn.update(
        'tb_workout_exercise',
        {'deleted_at': now, 'updated_at': now},
        where: 'we_id = ? AND deleted_at IS NULL',
        whereArgs: [workoutExerciseId],
      );
    });
  }

  @override
  Future<List<WorkoutPersonalRecord>> detectPersonalRecords(
    int userId,
    WorkoutSessionEntity session,
  ) async {
    final exerciseIds = session.exerciseList
        .where((e) => !e.isSkipped && e.exerciseId > 0)
        .map((e) => e.exerciseId)
        .toSet()
        .toList();
    if (exerciseIds.isEmpty) return [];

    final db = await dbHelper.database;
    final placeholders = List.filled(exerciseIds.length, '?').join(',');
    final excludeCurrentSql = session.workoutSessionId != null
        ? 'AND ws.ws_id != ?'
        : '';
    final args = <dynamic>[
      userId,
      if (session.workoutSessionId != null) session.workoutSessionId,
      ...exerciseIds,
    ];

    final histRows = await db.rawQuery('''
      SELECT
        we.we_exercise_id AS exercise_id,
        wset.wset_actual_weight AS weight,
        wset.wset_actual_reps AS reps,
        wset.wset_actual_duration AS duration,
        wset.wset_actual_distance AS distance
      FROM tb_workout_set wset
      INNER JOIN tb_workout_exercise we ON we.we_id = wset.wset_we_id
      INNER JOIN tb_workout_session ws ON ws.ws_id = we.we_ws_id
      WHERE ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
        AND we.deleted_at IS NULL
        AND wset.deleted_at IS NULL
        AND wset.wset_is_completed = 1
        AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
        $excludeCurrentSql
        AND we.we_exercise_id IN ($placeholders)
      ''', args);

    final histMaxWeight = <int, double>{};
    final histMax1RM = <int, double>{};
    final histMaxReps = <int, double>{};
    final histMaxDuration = <int, double>{};
    final histMaxDistance = <int, double>{};

    for (final row in histRows) {
      final exId = row['exercise_id'] as int? ?? 0;
      if (exId <= 0) continue;
      final w = (row['weight'] as num?)?.toDouble() ?? 0.0;
      final r = (row['reps'] as num?)?.toInt() ?? 0;
      final d = (row['duration'] as num?)?.toDouble() ?? 0.0;
      final dist = (row['distance'] as num?)?.toDouble() ?? 0.0;

      if (w > (histMaxWeight[exId] ?? 0)) histMaxWeight[exId] = w;
      if (r > (histMaxReps[exId] ?? 0)) histMaxReps[exId] = r.toDouble();
      final est1rm = WorkoutSummaryCalculator.estimate1RM(w, r);
      if (est1rm > (histMax1RM[exId] ?? 0)) histMax1RM[exId] = est1rm;
      if (d > (histMaxDuration[exId] ?? 0)) histMaxDuration[exId] = d;
      if (dist > (histMaxDistance[exId] ?? 0)) histMaxDistance[exId] = dist;
    }

    final records = <WorkoutPersonalRecord>[];
    final seenRecordKeys = <String>{};

    for (final ex in session.exerciseList) {
      if (ex.isSkipped) continue;
      final exId = ex.exerciseId;
      final exName = ex.exerciseName ?? 'Exercise';
      final workingSets = ex.setValueList
          .where((s) => s.isCompleted && s.setType != 'warmup')
          .toList();
      if (workingSets.isEmpty) continue;

      double bestW = 0;
      double best1RM = 0;
      double bestReps = 0;
      double bestDur = 0;
      double bestDist = 0;

      for (final s in workingSets) {
        final w = s.setWeight ?? 0;
        final r = s.setRepsCount ?? 0;
        final d = (s.setDuration ?? 0).toDouble();
        final dist = (s.setDistance ?? 0).toDouble();

        if (w > bestW) bestW = w;
        if (r > bestReps) bestReps = r.toDouble();
        final est = WorkoutSummaryCalculator.estimate1RM(w, r);
        if (est > best1RM) best1RM = est;
        if (d > bestDur) bestDur = d;
        if (dist > bestDist) bestDist = dist;
      }

      void tryAdd(String type, double best, double? prev, String unit) {
        if (best <= 0) return;
        if (prev != null && best <= prev) return;
        final key = '$exId:$type';
        if (!seenRecordKeys.add(key)) return;
        records.add(
          WorkoutPersonalRecord(
            exerciseId: exId,
            exerciseName: exName,
            recordType: type,
            newValue: best,
            previousBest: prev,
            unit: unit,
          ),
        );
      }

      if (bestW > 0) {
        tryAdd('Heaviest Weight', bestW, histMaxWeight[exId], 'kg');
        if (best1RM > 0) {
          tryAdd('Best Est. 1RM', best1RM, histMax1RM[exId], 'kg');
        }
      } else if (bestReps > 0) {
        tryAdd('Max Reps', bestReps, histMaxReps[exId], 'reps');
      }
      if (bestDur > 0 && bestW == 0 && bestReps == 0) {
        tryAdd('Max Duration', bestDur, histMaxDuration[exId], 's');
      }
      if (bestDist > 0) {
        tryAdd('Max Distance', bestDist, histMaxDistance[exId], 'm');
      }
    }

    return records;
  }

  @override
  Future<Map<int, ({List<String> primary, List<String> secondary})>>
  getExerciseMusclesMap(List<int> exerciseIds) async {
    final uniqueIds = exerciseIds.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) return {};

    final db = await dbHelper.database;
    final placeholders = List.filled(uniqueIds.length, '?').join(',');

    final muscleRows = await db.rawQuery('''
      SELECT em_exercise_id, em_muscle_name, em_is_primary
      FROM tb_exercise_muscle
      WHERE em_exercise_id IN ($placeholders) AND deleted_at IS NULL
      ''', uniqueIds);

    final map = <int, ({List<String> primary, List<String> secondary})>{};
    for (final row in muscleRows) {
      final exId = row['em_exercise_id'] as int? ?? 0;
      final name = (row['em_muscle_name'] as String? ?? '').trim();
      final isPrimary = (row['em_is_primary'] as int? ?? 1) == 1;
      if (exId <= 0 || name.isEmpty) continue;
      map.putIfAbsent(exId, () => (primary: <String>[], secondary: <String>[]));
      if (isPrimary) {
        map[exId]!.primary.add(name);
      } else {
        map[exId]!.secondary.add(name);
      }
    }

    // Fallback to tb_exercise_mtr columns if tb_exercise_muscle had no rows
    final missingIds = uniqueIds.where((id) => !map.containsKey(id)).toList();
    if (missingIds.isNotEmpty) {
      final mPlaceholders = List.filled(missingIds.length, '?').join(',');
      final exRows = await db.rawQuery('''
        SELECT exercise_id, exercise_primary_muscle, exercise_other_muscle
        FROM tb_exercise_mtr
        WHERE exercise_id IN ($mPlaceholders) AND deleted_at IS NULL
        ''', missingIds);
      for (final row in exRows) {
        final exId = row['exercise_id'] as int? ?? 0;
        final pRaw = (row['exercise_primary_muscle'] as String? ?? '');
        final sRaw = (row['exercise_other_muscle'] as String? ?? '');
        final primary = pRaw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final secondary = sRaw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (primary.isNotEmpty || secondary.isNotEmpty) {
          map[exId] = (primary: primary, secondary: secondary);
        }
      }
    }

    return map;
  }

  @override
  Future<List<RoutineTargetDiffItem>> previewRoutineTargetUpdates(
    int routineId,
    WorkoutSessionEntity session,
  ) async {
    if (routineId <= 0) return [];
    final db = await dbHelper.database;

    final routineRows = await db.rawQuery(
      '''
      SELECT rd.rd_exercise_id, rs.rs_set, rs.rs_weight, rs.rs_reps
      FROM tb_routine_detail rd
      INNER JOIN tb_routine_set rs ON rs.rs_rd_id = rd.rd_id
      WHERE rd.rd_rh_id = ? AND rd.deleted_at IS NULL AND rs.deleted_at IS NULL
      ORDER BY rd.rd_order ASC, rs.rs_set ASC
      ''',
      [routineId],
    );

    final existingTargets = <String, ({double? weight, int? reps})>{};
    for (final r in routineRows) {
      final exId = r['rd_exercise_id'] as int? ?? 0;
      final setIdx = r['rs_set'] as int? ?? 0;
      existingTargets['$exId:$setIdx'] = (
        weight: (r['rs_weight'] as num?)?.toDouble(),
        reps: r['rs_reps'] as int?,
      );
    }

    final diffs = <RoutineTargetDiffItem>[];
    for (final ex in session.exerciseList) {
      if (ex.isSkipped) continue;
      final workingSets = ex.setValueList
          .where((s) => s.isCompleted && s.setType != 'warmup')
          .toList();
      for (int i = 0; i < workingSets.length; i++) {
        final s = workingSets[i];
        final setIdx = i + 1;
        final existing = existingTargets['${ex.exerciseId}:$setIdx'];
        if (existing == null) continue;

        final newW = s.setWeight;
        final newR = s.setRepsCount;
        final weightChanged =
            newW != null && newW > 0 && newW != existing.weight;
        final repsChanged = newR != null && newR > 0 && newR != existing.reps;
        if (weightChanged || repsChanged) {
          diffs.add(
            RoutineTargetDiffItem(
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName ?? 'Exercise',
              setIndex: setIdx,
              oldWeight: existing.weight,
              newWeight: weightChanged ? newW : existing.weight,
              oldReps: existing.reps,
              newReps: repsChanged ? newR : existing.reps,
            ),
          );
        }
      }
    }
    return diffs;
  }

  @override
  Future<void> applyRoutineTargetUpdates(
    int routineId,
    WorkoutSessionEntity session,
  ) async {
    if (routineId <= 0) return;
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final details = await txn.query(
        'tb_routine_detail',
        columns: ['rd_id', 'rd_exercise_id'],
        where: 'rd_rh_id = ? AND deleted_at IS NULL',
        whereArgs: [routineId],
      );
      final rdByExerciseId = <int, int>{};
      for (final d in details) {
        final exId = d['rd_exercise_id'] as int?;
        final rdId = d['rd_id'] as int?;
        if (exId != null && rdId != null) {
          rdByExerciseId[exId] = rdId;
        }
      }

      for (final ex in session.exerciseList) {
        if (ex.isSkipped) continue;
        final rdId = rdByExerciseId[ex.exerciseId];
        if (rdId == null) continue;

        final workingSets = ex.setValueList
            .where((s) => s.isCompleted && s.setType != 'warmup')
            .toList();

        for (int i = 0; i < workingSets.length; i++) {
          final s = workingSets[i];
          final setIdx = i + 1;
          final updateFields = <String, dynamic>{'updated_at': now};
          if (s.setWeight != null && s.setWeight! > 0) {
            updateFields['rs_weight'] = s.setWeight;
          }
          if (s.setRepsCount != null && s.setRepsCount! > 0) {
            updateFields['rs_reps'] = s.setRepsCount;
          }
          if (updateFields.length > 1) {
            await txn.update(
              'tb_routine_set',
              updateFields,
              where: 'rs_rd_id = ? AND rs_set = ? AND deleted_at IS NULL',
              whereArgs: [rdId, setIdx],
            );
          }
        }
      }
    });
  }

  @override
  Future<List<({WorkoutSessionEntity session, int exerciseCount})>>
  getWorkoutHistory(int userId) async {
    final db = await dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        ws.*,
        (
          SELECT COUNT(*)
          FROM tb_workout_exercise we
          WHERE we.we_ws_id = ws.ws_id
            AND we.deleted_at IS NULL
            AND COALESCE(we.we_is_skipped, 0) = 0
        ) AS exercise_count
      FROM tb_workout_session ws
      WHERE ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
      ORDER BY ws.ws_start_time DESC, ws.ws_id DESC
      ''',
      [userId],
    );

    return rows.map((r) {
      final startTime =
          DateTime.tryParse(r['ws_start_time'] as String? ?? '') ??
          DateTime.now();
      final endTime = r['ws_end_time'] != null
          ? DateTime.tryParse(r['ws_end_time'] as String)
          : null;
      final session = WorkoutSessionEntity(
        workoutSessionId: r['ws_id'] as int,
        routineId: (r['ws_rh_id'] as int?) ?? 0,
        routineName: (r['ws_routine_name'] as String?) ?? 'Workout',
        userId: (r['ws_user_id'] as int?) ?? userId,
        startTime: startTime,
        endTime: endTime,
        notes: r['ws_notes'] as String?,
        totalSets: (r['ws_total_sets'] as int?) ?? 0,
        totalVolume: (r['ws_total_volume'] as num?)?.toDouble() ?? 0.0,
        durationMs: (r['ws_total_duration'] as num?)?.toInt() ?? 0,
        isCompleted: true,
      );
      return (
        session: session,
        exerciseCount: (r['exercise_count'] as int?) ?? 0,
      );
    }).toList();
  }

  @override
  Future<WorkoutSessionEntity?> getWorkoutSessionDetail(
    int workoutSessionId,
  ) async {
    final db = await dbHelper.database;
    final sessionRows = await db.query(
      'tb_workout_session',
      where: 'ws_id = ? AND deleted_at IS NULL',
      whereArgs: [workoutSessionId],
      limit: 1,
    );
    if (sessionRows.isEmpty) return null;

    final sRow = sessionRows.first;
    final exerciseRows = await db.rawQuery(
      '''
      SELECT
        we.*,
        e.exercise_name,
        e.exercise_etm_id AS exercise_type_id,
        e.exercise_image_url,
        (
          SELECT GROUP_CONCAT(em.em_muscle_name, ', ')
          FROM tb_exercise_muscle em
          WHERE em.em_exercise_id = e.exercise_id AND em.deleted_at IS NULL
        ) AS muscle_names
      FROM tb_workout_exercise we
      LEFT JOIN tb_exercise_mtr e ON e.exercise_id = we.we_exercise_id
      WHERE we.we_ws_id = ? AND we.deleted_at IS NULL
      ORDER BY we.we_order ASC, we.we_id ASC
      ''',
      [workoutSessionId],
    );

    final exercises = <RoutineExerciseEntity>[];
    for (final exRow in exerciseRows) {
      final weId = exRow['we_id'] as int;
      final exId = exRow['we_exercise_id'] as int? ?? 0;

      final setRows = await db.query(
        'tb_workout_set',
        where: 'wset_we_id = ? AND deleted_at IS NULL',
        whereArgs: [weId],
        orderBy: 'wset_set ASC, wset_id ASC',
      );

      final sets = <RoutineSetEntity>[];
      for (int j = 0; j < setRows.length; j++) {
        final sr = setRows[j];
        sets.add(
          RoutineSetEntity(
            workoutSetId: sr['wset_id'] as int?,
            setId: sr['wset_rs_id'] as int?,
            setCount: (sr['wset_set'] as int?) ?? (j + 1),
            setWeight: (sr['wset_actual_weight'] as num?)?.toDouble(),
            setRepsCount: sr['wset_actual_reps'] as int?,
            setDuration: (sr['wset_actual_duration'] as num?)?.toInt(),
            setDistance: sr['wset_actual_distance'] as int?,
            setType: (sr['wset_set_type'] as String?) ?? 'normal',
            rpe: (sr['wset_rpe'] as num?)?.toDouble(),
            isCompleted: (sr['wset_is_completed'] as int? ?? 0) == 1,
            completedAt: sr['wset_completed_at'] != null
                ? DateTime.tryParse(sr['wset_completed_at'] as String)
                : null,
          ),
        );
      }

      final musclesRaw = (exRow['muscle_names'] as String?) ?? '';
      exercises.add(
        RoutineExerciseEntity(
          workoutExerciseId: weId,
          exerciseId: exId,
          exerciseName: exRow['exercise_name'] as String?,
          exerciseImageUrl: exRow['exercise_image_url'] as String?,
          routineID: sRow['ws_rh_id'] as int?,
          routineName: sRow['ws_routine_name'] as String?,
          exerciseSeqNo: exRow['we_order'] as int?,
          supersetGroup: exRow['we_superset_group'] as int?,
          isSkipped: (exRow['we_is_skipped'] as int? ?? 0) == 1,
          exerciseNote: exRow['we_notes'] as String?,
          exerciseType: (exRow['exercise_type_id'] as int?) ?? 1,
          exerciseBodyParts: musclesRaw.isEmpty
              ? const []
              : musclesRaw.split(', ').where((e) => e.isNotEmpty).toList(),
          setValueList: sets,
        ),
      );
    }

    final startTime =
        DateTime.tryParse(sRow['ws_start_time'] as String? ?? '') ??
        DateTime.now();
    final endTime = sRow['ws_end_time'] != null
        ? DateTime.tryParse(sRow['ws_end_time'] as String)
        : null;

    return WorkoutSessionEntity(
      workoutSessionId: workoutSessionId,
      routineId: (sRow['ws_rh_id'] as int?) ?? 0,
      routineName: (sRow['ws_routine_name'] as String?) ?? 'Workout',
      userId: (sRow['ws_user_id'] as int?) ?? 0,
      startTime: startTime,
      endTime: endTime,
      notes: sRow['ws_notes'] as String?,
      totalSets: (sRow['ws_total_sets'] as int?) ?? 0,
      totalVolume: (sRow['ws_total_volume'] as num?)?.toDouble() ?? 0.0,
      durationMs: (sRow['ws_total_duration'] as num?)?.toInt() ?? 0,
      exerciseList: exercises,
      isCompleted: (sRow['ws_status'] as int? ?? 1) == 1,
    );
  }

  @override
  Future<WorkoutSessionEntity> updateHistoricalWorkout(
    WorkoutSessionEntity session,
  ) async {
    final wsId = session.workoutSessionId;
    if (wsId == null) {
      throw ArgumentError('workoutSessionId is required for editing history.');
    }

    final stats = WorkoutSummaryCalculator.computeStats(session);
    final updatedSession = session.copyWith(
      totalSets: stats.totalCompletedSets,
      totalVolume: stats.totalVolumeKg,
      isCompleted: true,
    );

    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        'tb_workout_session',
        {
          'ws_notes': updatedSession.notes,
          'ws_total_sets': updatedSession.totalSets,
          'ws_total_volume': updatedSession.totalVolume,
          'updated_at': now,
        },
        where: 'ws_id = ? AND deleted_at IS NULL',
        whereArgs: [wsId],
      );

      // Soft-delete exercises that were removed
      final existingWeRows = await txn.query(
        'tb_workout_exercise',
        columns: ['we_id'],
        where: 'we_ws_id = ? AND deleted_at IS NULL',
        whereArgs: [wsId],
      );
      final keptWeIds = updatedSession.exerciseList
          .map((e) => e.workoutExerciseId)
          .whereType<int>()
          .toSet();
      for (final row in existingWeRows) {
        final existingId = row['we_id'] as int;
        if (!keptWeIds.contains(existingId)) {
          await txn.update(
            'tb_workout_set',
            {'deleted_at': now, 'updated_at': now},
            where: 'wset_we_id = ? AND deleted_at IS NULL',
            whereArgs: [existingId],
          );
          await txn.update(
            'tb_workout_exercise',
            {'deleted_at': now, 'updated_at': now},
            where: 'we_id = ? AND deleted_at IS NULL',
            whereArgs: [existingId],
          );
        }
      }

      // Upsert remaining/new exercises and their sets
      for (int i = 0; i < updatedSession.exerciseList.length; i++) {
        final ex = updatedSession.exerciseList[i];
        int weId;
        if (ex.workoutExerciseId != null) {
          weId = ex.workoutExerciseId!;
          await txn.update(
            'tb_workout_exercise',
            {
              'we_order': i + 1,
              'we_notes': ex.exerciseNote,
              'we_is_skipped': ex.isSkipped ? 1 : 0,
              'updated_at': now,
            },
            where: 'we_id = ? AND deleted_at IS NULL',
            whereArgs: [weId],
          );
        } else {
          weId = await txn.insert('tb_workout_exercise', {
            'sync_id': UuidGenerator.v4(),
            'we_ws_id': wsId,
            'we_exercise_id': ex.exerciseId,
            'we_order': i + 1,
            'we_notes': ex.exerciseNote,
            'we_is_skipped': ex.isSkipped ? 1 : 0,
            'we_superset_group': ex.supersetGroup,
            'timestamp': now,
            'created_at': now,
            'updated_at': now,
          });
          ex.workoutExerciseId = weId;
        }

        // Soft-delete sets removed from this exercise
        final existingSetRows = await txn.query(
          'tb_workout_set',
          columns: ['wset_id'],
          where: 'wset_we_id = ? AND deleted_at IS NULL',
          whereArgs: [weId],
        );
        final keptSetIds = ex.setValueList
            .map((s) => s.workoutSetId)
            .whereType<int>()
            .toSet();
        for (final sr in existingSetRows) {
          final existingSetId = sr['wset_id'] as int;
          if (!keptSetIds.contains(existingSetId)) {
            await txn.update(
              'tb_workout_set',
              {'deleted_at': now, 'updated_at': now},
              where: 'wset_id = ? AND deleted_at IS NULL',
              whereArgs: [existingSetId],
            );
          }
        }

        for (int j = 0; j < ex.setValueList.length; j++) {
          final s = ex.setValueList[j];
          final setIdx = j + 1;
          s.setCount = setIdx;
          final completedAt = s.isCompleted
              ? (s.completedAt?.toIso8601String() ?? now)
              : null;
          if (s.workoutSetId != null) {
            await txn.update(
              'tb_workout_set',
              {
                'wset_set': setIdx,
                'wset_actual_reps': s.setRepsCount,
                'wset_actual_weight': s.setWeight,
                'wset_actual_duration': s.setDuration,
                'wset_actual_distance': s.setDistance,
                'wset_set_type': s.setType,
                'wset_rpe': s.rpe,
                'wset_is_completed': s.isCompleted ? 1 : 0,
                'wset_completed_at': completedAt,
                'updated_at': now,
              },
              where: 'wset_id = ? AND deleted_at IS NULL',
              whereArgs: [s.workoutSetId],
            );
          } else {
            final newSetId = await txn.insert('tb_workout_set', {
              'sync_id': UuidGenerator.v4(),
              'wset_we_id': weId,
              'wset_rs_id': (s.setId != null && s.setId! > 0) ? s.setId : null,
              'wset_set': setIdx,
              'wset_actual_reps': s.setRepsCount,
              'wset_actual_weight': s.setWeight,
              'wset_actual_duration': s.setDuration,
              'wset_actual_distance': s.setDistance,
              'wset_set_type': s.setType,
              'wset_rpe': s.rpe,
              'wset_is_completed': s.isCompleted ? 1 : 0,
              'wset_completed_at': completedAt,
              'timestamp': now,
              'created_at': now,
              'updated_at': now,
            });
            s.workoutSetId = newSetId;
          }
        }
      }
    });

    return updatedSession;
  }

  @override
  Future<void> softDeleteWorkoutSession(int workoutSessionId) async {
    await discardActiveWorkoutSession(workoutSessionId);
  }
}
