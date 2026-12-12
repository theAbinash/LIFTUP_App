import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/workout/data/models/routine_exercise_model.dart';
import 'package:liftup/feature/workout/data/models/routine_model.dart';
import 'package:liftup/feature/workout/data/models/routine_set_model.dart';
import 'package:liftup/feature/workout/data/models/workout_set_model.dart';
import 'package:liftup/feature/workout/domain/entities/routine_folder_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';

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
  Future<List<WorkoutSetModel>> getWorkoutSetsForExercise(int workoutExerciseId);
  Future<int> updateWorkoutSet(WorkoutSetModel set);
  Future<int> completeWorkoutSet(
    int workoutSetId, {
    bool isCompleted = true,
    double? rpe,
  });
  Future<int> softDeleteWorkoutSet(int workoutSetId);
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
      WHERE user_id = ?
      ORDER BY routine_order, routine_id, exercise_seq_no, workout_id, set_id;
    ''',
      [userId],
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
      final wsId = await txn.insert('tb_workout_session', {
        'sync_id': UuidGenerator.v4(),
        'ws_rh_id': session.routineId,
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

      for (int i = 0; i < session.exerciseList.length; i++) {
        final ex = session.exerciseList[i];

        final weId = await txn.insert('tb_workout_exercise', {
          'sync_id': UuidGenerator.v4(),
          'we_ws_id': wsId,
          'we_exercise_id': ex.exerciseId,
          'we_order': ex.exerciseSeqNo ?? (i + 1),
          'we_notes': ex.exerciseNote,
          'timestamp': now,
          'created_at': now,
          'updated_at': now,
        });

        for (int j = 0; j < ex.setValueList.length; j++) {
          final set = ex.setValueList[j];

          await txn.insert('tb_workout_set', {
            'sync_id': UuidGenerator.v4(),
            'wset_we_id': weId,
            'wset_rs_id': set.setId,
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
}
