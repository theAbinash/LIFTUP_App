import 'package:flutter_test/flutter_test.dart';
import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:liftup/feature/workout/data/datasources/local/exercise_local_data_source.dart';
import 'package:liftup/feature/workout/data/datasources/local/routine_local_data_source.dart';
import 'package:liftup/feature/workout/domain/usecases/filter_exercise_usecase.dart';
import 'package:liftup/feature/workout/data/models/routine_exercise_model.dart';
import 'package:liftup/feature/workout/data/models/routine_model.dart';
import 'package:liftup/feature/workout/data/models/routine_set_model.dart';
import 'package:liftup/feature/workout/data/models/workout_set_model.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_summary_entity.dart';
import 'package:liftup/feature/workout/presentation/widgets/plate_calculator_sheet.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<Database> openFreshV2Db() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: DBHelper.databaseVersion,
        onCreate: DBHelper.createTables,
        onOpen: (db) async => db.execute('PRAGMA foreign_keys = ON;'),
        singleInstance: false,
      ),
    );
    DBHelper.setTestDatabase(db);
    return db;
  }

  group('LiftUp Database Architecture & Migration Tests', () {
    test('UuidGenerator generates valid unique v4 UUIDs', () {
      final uuids = List.generate(50, (_) => UuidGenerator.v4()).toSet();
      expect(uuids.length, 50);
      final regex = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      for (final id in uuids) {
        expect(regex.hasMatch(id), isTrue);
      }
    });

    test('WeightConverter stores canonical kg and converts to lbs', () {
      final kg = WeightConverter.toStorageKg(220.462262185, unit: 'lbs');
      expect(kg, closeTo(100.0, 0.001));
      expect(WeightConverter.fromStorageKg(100.0, unit: 'lbs'), closeTo(220.46, 0.01));
      expect(WeightConverter.formatWeight(80.0, unit: 'kg'), '80.0 kg');
    });

    test('v1 schema creates all 14 tables, audit columns, and view', () async {
      final db = await openFreshV2Db();

      final tables = (await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      )).map((r) => r['name']).toSet();

      expect(
        tables,
        containsAll([
          'tb_person_mtr',
          'tb_exercise_mtr',
          'tb_exercise_type_mtr',
          'tb_exercise_muscle',
          'tb_routine_header',
          'tb_routine_detail',
          'tb_routine_set',
          'tb_workout_session',
          'tb_workout_exercise',
          'tb_workout_set',
          'tb_workout_media',
          'tb_body_weight',
          'tb_body_measurement',
          'tb_user_settings',
        ]),
      );

      final workoutSetCols = (await db.rawQuery(
        'PRAGMA table_info(tb_workout_set)',
      )).map((r) => r['name']).toSet();
      expect(
        workoutSetCols,
        containsAll([
          'sync_id',
          'wset_set_type',
          'wset_rpe',
          'wset_is_completed',
          'wset_completed_at',
          'created_at',
          'updated_at',
          'deleted_at',
        ]),
      );

      await db.close();
    });

    test('Workout sets CRUD, completion, soft delete, and FK constraints', () async {
      final db = await openFreshV2Db();
      final ds = RoutineLocalDataSourceImpl(dbHelper: DBHelper());

      await db.insert('tb_person_mtr', {'person_id': 1, 'person_user_name': 'u1'});
      await db.insert('tb_exercise_mtr', {'exercise_id': 1, 'exercise_name': 'Squat'});
      final rhId = await ds.saveRoutineHeader(
        RoutineModel(routineId: 0, routineName: 'Leg Day', routineCreatedPersonId: 1),
      );
      final rdId = await ds.saveRoutineDetail(
        RoutineExerciseModel(exerciseId: 1, routineID: rhId, setValueList: [], exerciseType: 2),
      );
      final rsId = await ds.saveWorkoutSet(
        RoutineSetModel(setRoutineDetailId: rdId, setCount: 1, setWeight: 100.0, setRepsCount: 5),
      );

      await ds.saveUserWorkoutData(
        WorkoutSessionEntity(
          workoutSessionId: null,
          routineId: rhId,
          routineName: 'Leg Day',
          userId: 1,
          startTime: DateTime.now(),
          endTime: DateTime.now(),
          isCompleted: true,
          totalSets: 2,
          totalVolume: 1000,
          durationMs: 1800000,
          exerciseList: [
            RoutineExerciseEntity(
              exerciseId: 1,
              exerciseType: 2,
              setValueList: [
                RoutineSetEntity(
                  setId: rsId,
                  setCount: 1,
                  setWeight: 100.0,
                  setRepsCount: 5,
                  setType: 'normal',
                  rpe: 8.5,
                  isCompleted: true,
                ),
                RoutineSetEntity(
                  setCount: 2,
                  setWeight: 105.0,
                  setRepsCount: 5,
                  setType: 'dropset',
                  isCompleted: false,
                ),
              ],
            ),
          ],
        ),
      );

      final weRow = (await db.query('tb_workout_exercise')).first;
      final weId = weRow['we_id'] as int;
      final sets = await ds.getWorkoutSetsForExercise(weId);
      expect(sets.length, 2);
      expect(sets[0].isCompleted, isTrue);
      expect(sets[0].rpe, 8.5);
      expect(sets[1].isCompleted, isFalse);
      expect(sets[1].setType, 'dropset');

      // Complete second set individually
      await ds.completeWorkoutSet(sets[1].workoutSetId!, rpe: 9.0);
      final updatedSets = await ds.getWorkoutSetsForExercise(weId);
      expect(updatedSets[1].isCompleted, isTrue);
      expect(updatedSets[1].rpe, 9.0);
      expect(updatedSets[1].completedAt, isNotNull);

      // Soft delete first set without affecting second set
      await ds.softDeleteWorkoutSet(sets[0].workoutSetId!);
      final afterDelete = await ds.getWorkoutSetsForExercise(weId);
      expect(afterDelete.length, 1);
      expect(afterDelete.first.workoutSetId, sets[1].workoutSetId);

      // Soft delete routine hides it from vw_routine_full
      expect((await ds.getRoutineList(1)).isNotEmpty, isTrue);
      await ds.softDeleteRoutine(rhId);
      expect((await ds.getRoutineList(1)).isEmpty, isTrue);

      // FK constraint enforcement check
      expect(
        () => ds.insertWorkoutSet(
          const WorkoutSetModel(workoutExerciseId: 99999, setIndex: 1),
        ),
        throwsA(isA<DatabaseException>()),
      );

      await db.close();
    });

    test('Body weight (kg), measurements, and user settings CRUD', () async {
      final db = await openFreshV2Db();
      final healthDs = UserHealthLocalDataSource(dbHelper: DBHelper());

      final bwId = await healthDs.addBodyWeight(
        userId: 1,
        weight: 176.37,
        inputUnit: 'lbs',
      );
      final weights = await healthDs.getBodyWeights(1);
      expect(weights.length, 1);
      expect(weights.first['bw_weight_kg'] as double, closeTo(80.0, 0.05));

      await healthDs.softDeleteBodyWeight(bwId);
      expect((await healthDs.getBodyWeights(1)).isEmpty, isTrue);

      await healthDs.addBodyMeasurement(
        userId: 1,
        partName: 'chest',
        value: 102.5,
      );
      expect((await healthDs.getBodyMeasurements(1)).length, 1);

      await healthDs.upsertUserSettings(
        userId: 1,
        weightUnit: 'lbs',
        themeMode: 'dark',
      );
      final settings = await healthDs.getUserSettings(1);
      expect(settings?['us_weight_unit'], 'lbs');
      expect(settings?['us_theme_mode'], 'dark');

      await db.close();
    });

    test('Phase 2: Custom exercises, filters, supersets, reordering, and folders', () async {
      final db = await openFreshV2Db();
      final exDs = ExerciseLocalDataSourceImpl(dbHelper: DBHelper());
      final routineDs = RoutineLocalDataSourceImpl(dbHelper: DBHelper());

      await db.insert('tb_person_mtr', {'person_id': 1, 'person_user_name': 'u1'});

      final custom = await exDs.createCustomExercise(
        name: 'Custom Landmine Press',
        equipments: ['Barbell'],
        primaryMuscles: ['Shoulders'],
        secondaryMuscles: ['Triceps'],
        trackingType: 2,
        instructions: 'Press at 45 degrees',
      );
      expect(custom.isCustom, isTrue);
      expect(custom.exerciseInstructions, 'Press at 45 degrees');

      final custom2 = await exDs.createCustomExercise(
        name: 'Plank Hold',
        equipments: ['Body Weight'],
        primaryMuscles: ['Core'],
        trackingType: 4,
      );

      final allEx = await exDs.getExerciseList();
      expect(allEx.length, 2);

      // Filter by name, muscle, equipment, and tracking type
      final filter = FilterExerciseUsecase();
      final filtered = filter(
        allEx,
        searchQuery: 'landmine',
        equipments: ['Barbell'],
        muscles: ['Shoulders'],
        trackingTypes: [2],
      );
      expect(filtered.length, 1);
      expect(filtered.first.exerciseId, custom.exerciseId);

      // Create folder, routine with superset & order, and verify persistence
      final folder = await routineDs.createFolder(1, 'PPL Split');
      final rhId = await routineDs.saveRoutineHeader(
        RoutineModel(
          routineId: 0,
          routineName: 'Push Day',
          routineCreatedPersonId: 1,
          folderId: folder.folderId,
        ),
      );
      await routineDs.updateRoutine(
        RoutineModel(
          routineId: rhId,
          routineName: 'Push Day',
          routineCreatedPersonId: 1,
          folderId: folder.folderId,
          workoutList: [
            RoutineExerciseEntity(
              exerciseId: custom.exerciseId,
              exerciseType: custom.exerciseType,
              supersetGroup: 1,
              setValueList: [RoutineSetEntity(setCount: 1, setWeight: 40, setRepsCount: 10)],
            ),
            RoutineExerciseEntity(
              exerciseId: custom2.exerciseId,
              exerciseType: custom2.exerciseType,
              supersetGroup: 1,
              setValueList: [RoutineSetEntity(setCount: 1, setDuration: 60)],
            ),
          ],
        ),
      );

      final rows = await routineDs.getRoutineDetails(rhId);
      expect(rows.length, 2);
      expect(rows[0]['routine_folder_id'], folder.folderId);
      expect(rows[0]['exercise_seq_no'], 1);
      expect(rows[0]['superset_group'], 1);
      expect(rows[1]['exercise_seq_no'], 2);
      expect(rows[1]['superset_group'], 1);

      await db.close();
    });

    test('Phase 3: Active session recovery, no duplicate sessions, previous performance, set types & RPE, plate calculator', () async {
      final db = await openFreshV2Db();
      final routineDs = RoutineLocalDataSourceImpl(dbHelper: DBHelper());

      await db.insert('tb_person_mtr', {'person_id': 1, 'person_user_name': 'u1'});
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 101,
        'exercise_name': 'Barbell Bench Press',
        'exercise_etm_id': 1,
      });
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 102,
        'exercise_name': 'Incline Dumbbell Press',
        'exercise_etm_id': 1,
      });

      // 1. Seed a completed workout session (ws_status = 1)
      final completedSession = WorkoutSessionEntity(
        workoutSessionId: null,
        routineId: 0,
        routineName: 'Push History',
        userId: 1,
        startTime: DateTime.now().subtract(const Duration(days: 2)),
        endTime: DateTime.now().subtract(const Duration(days: 2)).add(const Duration(minutes: 45)),
        isCompleted: true,
        totalSets: 2,
        totalVolume: 800,
        durationMs: 2700000,
        exerciseList: [
          RoutineExerciseEntity(
            exerciseId: 101,
            exerciseName: 'Barbell Bench Press',
            exerciseType: 1,
            setValueList: [
              RoutineSetEntity(
                setCount: 1,
                setWeight: 40,
                setRepsCount: 10,
                setType: 'warmup',
                isCompleted: true,
              ),
              RoutineSetEntity(
                setCount: 2,
                setWeight: 80,
                setRepsCount: 10,
                setType: 'normal',
                rpe: 8.5,
                isCompleted: true,
              ),
            ],
          ),
        ],
      );
      await routineDs.saveUserWorkoutData(completedSession);

      // 2. Start an active workout session (ws_status = 0)
      final active = await routineDs.startOrResumeWorkoutSession(
        WorkoutSessionEntity(
          workoutSessionId: null,
          routineId: 0,
          routineName: 'Today Push',
          userId: 1,
          startTime: DateTime.now(),
          exerciseList: [
            RoutineExerciseEntity(
              exerciseId: 101,
              exerciseName: 'Barbell Bench Press',
              exerciseType: 1,
              setValueList: [
                RoutineSetEntity(setCount: 1, setWeight: 0, setRepsCount: 0),
                RoutineSetEntity(setCount: 2, setWeight: 0, setRepsCount: 0),
              ],
            ),
          ],
        ),
      );
      expect(active.workoutSessionId, isNotNull);
      expect(active.exerciseList.first.workoutExerciseId, isNotNull);
      expect(active.exerciseList.first.setValueList.first.workoutSetId, isNotNull);

      // 3. Upsert set completion with setType = 'dropset' & RPE = 9.0
      final set2 = active.exerciseList.first.setValueList[1];
      set2.setWeight = 82.5;
      set2.setRepsCount = 8;
      set2.setType = 'dropset';
      set2.rpe = 9.0;
      set2.isCompleted = true;
      set2.completedAt = DateTime.now();
      await routineDs.upsertActiveWorkoutSet(
        active.exerciseList.first.workoutExerciseId!,
        set2,
      );

      // 4. Verify previous performance ignores unfinished ws_status = 0 and returns ws_status = 1
      final prevMap = await routineDs.getLatestPreviousPerformance(1, [101]);
      expect(prevMap[101]?[2]?.actualWeight, 80.0);
      expect(prevMap[101]?[2]?.actualReps, 10);

      // 5. Recover unfinished session on app restart
      final recovered = await routineDs.getUnfinishedWorkoutSession(1);
      expect(recovered, isNotNull);
      expect(recovered!.workoutSessionId, active.workoutSessionId);
      expect(recovered.exerciseList.first.setValueList[1].isCompleted, isTrue);
      expect(recovered.exerciseList.first.setValueList[1].setType, 'dropset');
      expect(recovered.exerciseList.first.setValueList[1].rpe, 9.0);
      expect(recovered.exerciseList.first.setValueList[1].prevSetWeight, 80.0);

      // 6. Finish recovered session in-place (must NOT create a duplicate session row)
      final finishedRecovered = recovered.copyWith(
        isCompleted: true,
        endTime: DateTime.now(),
      );
      await routineDs.saveUserWorkoutData(finishedRecovered);
      final sessionsCount = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM tb_workout_session WHERE deleted_at IS NULL',
      );
      expect(sessionsCount.first['cnt'], 2); // 1 historical + 1 newly finished
      expect(await routineDs.getUnfinishedWorkoutSession(1), isNull);

      // 7. Plate calculator math: 70 kg = 20 kg bar + 25 kg per side; 65 kg = 20 kg bar + 20 + 2.5 per side
      final plateRes = PlateCalculatorHelper.calculate(targetKg: 70.0, barKg: 20.0);
      expect(plateRes.isExact, isTrue);
      expect(plateRes.achievedKg, 70.0);
      expect(plateRes.platesPerSide[25.0], 1);

      final plateRes65 = PlateCalculatorHelper.calculate(targetKg: 65.0, barKg: 20.0);
      expect(plateRes65.isExact, isTrue);
      expect(plateRes65.platesPerSide[20.0], 1);
      expect(plateRes65.platesPerSide[2.5], 1);

      // Unachievable weight check (71 kg with 1.25 kg min plate)
      final oddRes = PlateCalculatorHelper.calculate(targetKg: 71.0, barKg: 20.0);
      expect(oddRes.isExact, isFalse);
      expect(oddRes.achievedKg, 70.0);

      await db.close();
    });

    test('Phase 4: Finish summary stats, PR detection excluding warm-ups, muscle distribution, and routine target updates', () async {
      final db = await openFreshV2Db();
      final routineDs = RoutineLocalDataSourceImpl(dbHelper: DBHelper());

      await db.insert('tb_person_mtr', {'person_id': 1, 'person_user_name': 'u1'});
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 201,
        'exercise_name': 'Squat',
        'exercise_etm_id': 1,
      });
      await db.insert('tb_exercise_muscle', {
        'em_exercise_id': 201,
        'em_muscle_name': 'Quads',
        'em_is_primary': 1,
      });
      await db.insert('tb_exercise_muscle', {
        'em_exercise_id': 201,
        'em_muscle_name': 'Glutes',
        'em_is_primary': 0,
      });

      final rhId = await routineDs.saveRoutineHeader(
        RoutineModel(
          routineId: 0,
          routineName: 'Leg Day',
          routineCreatedPersonId: 1,
        ),
      );
      await routineDs.updateRoutine(
        RoutineModel(
          routineId: rhId,
          routineName: 'Leg Day',
          routineCreatedPersonId: 1,
          workoutList: [
            RoutineExerciseEntity(
              exerciseId: 201,
              exerciseType: 1,
              setValueList: [
                RoutineSetEntity(setCount: 1, setWeight: 80, setRepsCount: 5),
              ],
            ),
          ],
        ),
      );

      await routineDs.saveUserWorkoutData(
        WorkoutSessionEntity(
          workoutSessionId: null,
          routineId: rhId,
          routineName: 'Leg Day',
          userId: 1,
          startTime: DateTime.now().subtract(const Duration(days: 3)),
          endTime: DateTime.now().subtract(const Duration(days: 3)).add(const Duration(minutes: 40)),
          isCompleted: true,
          exerciseList: [
            RoutineExerciseEntity(
              exerciseId: 201,
              exerciseName: 'Squat',
              exerciseType: 1,
              setValueList: [
                RoutineSetEntity(
                  setCount: 1,
                  setWeight: 90,
                  setRepsCount: 5,
                  setType: 'normal',
                  isCompleted: true,
                ),
              ],
            ),
          ],
        ),
      );

      final todaySession = WorkoutSessionEntity(
        workoutSessionId: null,
        routineId: rhId,
        routineName: 'Leg Day',
        userId: 1,
        startTime: DateTime.now().subtract(const Duration(minutes: 35)),
        endTime: DateTime.now(),
        durationMs: 2100000,
        isCompleted: true,
        exerciseList: [
          RoutineExerciseEntity(
            exerciseId: 201,
            exerciseName: 'Squat',
            exerciseType: 1,
            setValueList: [
              RoutineSetEntity(
                setCount: 1,
                setWeight: 120,
                setRepsCount: 1,
                setType: 'warmup',
                isCompleted: true,
              ),
              RoutineSetEntity(
                setCount: 2,
                setWeight: 100,
                setRepsCount: 5,
                setType: 'normal',
                isCompleted: true,
              ),
            ],
          ),
        ],
      );

      final musclesMap = await routineDs.getExerciseMusclesMap([201]);
      final stats = WorkoutSummaryCalculator.computeStats(
        todaySession,
        musclesMap: musclesMap,
      );
      expect(stats.totalCompletedSets, 2);
      expect(stats.totalWorkingSets, 1);
      expect(stats.totalVolumeKg, 500.0);
      expect(stats.totalReps, 5);
      expect(stats.musclesWorked['Quads'], 1.0);
      expect(stats.musclesWorked['Glutes'], 0.5);

      final prs = await routineDs.detectPersonalRecords(1, todaySession);
      final weightPr = prs.firstWhere((p) => p.recordType == 'Heaviest Weight');
      expect(weightPr.newValue, 100.0);
      expect(weightPr.previousBest, 90.0);

      final diffs = await routineDs.previewRoutineTargetUpdates(rhId, todaySession);
      expect(diffs.length, 1);
      expect(diffs.first.oldWeight, 80.0);
      expect(diffs.first.newWeight, 100.0);

      await routineDs.applyRoutineTargetUpdates(rhId, todaySession);
      final updatedRoutineRows = await routineDs.getRoutineDetails(rhId);
      expect((updatedRoutineRows.first['set_weight'] as num).toDouble(), 100.0);

      await db.close();
    });

    test('Phase 5: Workout history list, detail, non-destructive editing, and soft deletion', () async {
      final db = await openFreshV2Db();
      final routineDs = RoutineLocalDataSourceImpl(dbHelper: DBHelper());

      await db.insert('tb_person_mtr', {'person_id': 1, 'person_user_name': 'u1'});
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 301,
        'exercise_name': 'Deadlift',
        'exercise_etm_id': 1,
      });

      final rhId = await routineDs.saveRoutineHeader(
        RoutineModel(
          routineId: 0,
          routineName: 'Pull Day',
          routineCreatedPersonId: 1,
        ),
      );
      await routineDs.updateRoutine(
        RoutineModel(
          routineId: rhId,
          routineName: 'Pull Day',
          routineCreatedPersonId: 1,
          workoutList: [
            RoutineExerciseEntity(
              exerciseId: 301,
              exerciseType: 1,
              setValueList: [
                RoutineSetEntity(setCount: 1, setWeight: 100, setRepsCount: 5),
              ],
            ),
          ],
        ),
      );

      await routineDs.saveUserWorkoutData(
        WorkoutSessionEntity(
          workoutSessionId: null,
          routineId: rhId,
          routineName: 'Pull Day',
          userId: 1,
          startTime: DateTime(2026, 12, 10, 9, 0),
          endTime: DateTime(2026, 12, 10, 9, 45),
          durationMs: 2700000,
          totalSets: 1,
          totalVolume: 500,
          isCompleted: true,
          exerciseList: [
            RoutineExerciseEntity(
              exerciseId: 301,
              exerciseName: 'Deadlift',
              exerciseType: 1,
              setValueList: [
                RoutineSetEntity(
                  setCount: 1,
                  setWeight: 100,
                  setRepsCount: 5,
                  setType: 'normal',
                  rpe: 8.0,
                  isCompleted: true,
                ),
              ],
            ),
          ],
        ),
      );

      final history = await routineDs.getWorkoutHistory(1);
      expect(history.length, 1);
      expect(history.first.exerciseCount, 1);
      final wsId = history.first.session.workoutSessionId!;

      final detail = await routineDs.getWorkoutSessionDetail(wsId);
      expect(detail, isNotNull);
      expect(detail!.exerciseList.first.setValueList.first.rpe, 8.0);

      // Edit historical set weight 100 -> 120 and add a second set 120 x 3
      detail.exerciseList.first.setValueList.first.setWeight = 120;
      detail.exerciseList.first.setValueList.add(
        RoutineSetEntity(
          setCount: 2,
          setWeight: 120,
          setRepsCount: 3,
          setType: 'normal',
          isCompleted: true,
        ),
      );
      final updated = await routineDs.updateHistoricalWorkout(detail);
      expect(updated.totalSets, 2);
      expect(updated.totalVolume, 120 * 5 + 120 * 3); // 960

      // Verify original routine target (100 kg) was NOT modified!
      final routineRows = await routineDs.getRoutineDetails(rhId);
      expect((routineRows.first['set_weight'] as num).toDouble(), 100.0);

      // Soft delete workout session
      await routineDs.softDeleteWorkoutSession(wsId);
      expect((await routineDs.getWorkoutHistory(1)).isEmpty, isTrue);
      expect(await routineDs.getWorkoutSessionDetail(wsId), isNull);

      await db.close();
    });
  });
}
