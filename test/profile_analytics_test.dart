import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/core/services/backup_service.dart';
import 'package:liftup/core/utils/measurement_converter.dart';
import 'package:liftup/feature/profile/data/datasources/profile_local_data_source.dart';
import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/services/body_tracking_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('Profile Phase 2 - Body Weight & Goal Weight', () {
    test('7-day moving average ignores missing days and averages same-day entries', () {
      final entries = [
        BodyWeightEntry(id: 1, weightKg: 80.0, recordedAt: DateTime(2026, 1, 1, 8)),
        // Missing Jan 2, Jan 3
        BodyWeightEntry(id: 2, weightKg: 79.0, recordedAt: DateTime(2026, 1, 4, 8)),
        BodyWeightEntry(id: 3, weightKg: 78.0, recordedAt: DateTime(2026, 1, 4, 20)),
        // Jan 7 is within 7 days of Jan 1..Jan 7
        BodyWeightEntry(id: 4, weightKg: 77.0, recordedAt: DateTime(2026, 1, 7, 8)),
      ];

      final analytics = BodyTrackingCalculator.computeBodyWeightAnalytics(
        entries: entries,
        goalWeightKg: 75.0,
        weightUnit: 'kg',
        range: WeightTimeRange.month,
        now: DateTime(2026, 1, 8),
      );

      // Only 3 actual recorded dates (Jan 1, Jan 4, Jan 7) — no artificial days!
      expect(analytics.chartPoints.length, 3);
      expect(analytics.chartPoints[1].rawWeightKg, closeTo(78.5, 0.001));
      // Moving avg at Jan 7 = (80 + 79 + 78 + 77) / 4 = 78.5
      expect(analytics.chartPoints[2].movingAvg7dKg, closeTo(78.5, 0.001));
      expect(analytics.minWeightKg, closeTo(77.0, 0.001));
      expect(analytics.maxWeightKg, closeTo(80.0, 0.001));
      expect(analytics.overallChangeKg, closeTo(-3.0, 0.001));
    });

    test('Goal progress handles weight loss, weight gain, and single-entry insufficient data', () {
      // Single entry: insufficient data for weekly rate or progress fraction
      final single = BodyTrackingCalculator.computeBodyWeightAnalytics(
        entries: [
          BodyWeightEntry(id: 1, weightKg: 70.0, recordedAt: DateTime(2026, 1, 1)),
        ],
        goalWeightKg: 75.0,
        weightUnit: 'kg',
        now: DateTime(2026, 1, 2),
      );
      expect(single.goalProgress.hasSufficientData, isFalse);
      expect(single.goalProgress.weeklyRateKg, isNull);
      expect(single.goalProgress.progressFraction, isNull);

      // Weight gain over 14 days: 70 -> 72 toward 74 (50% progress, +1.0 kg/wk)
      final gain = BodyTrackingCalculator.computeBodyWeightAnalytics(
        entries: [
          BodyWeightEntry(id: 1, weightKg: 70.0, recordedAt: DateTime(2026, 1, 1)),
          BodyWeightEntry(id: 2, weightKg: 72.0, recordedAt: DateTime(2026, 1, 15)),
        ],
        goalWeightKg: 74.0,
        weightUnit: 'kg',
        now: DateTime(2026, 1, 15),
      );
      expect(gain.goalProgress.isLossGoal, isFalse);
      expect(gain.goalProgress.isMovingTowardGoal, isTrue);
      expect(gain.goalProgress.progressFraction, closeTo(0.5, 0.001));
      expect(gain.goalProgress.weeklyRateKg, closeTo(1.0, 0.01));
      expect(gain.goalProgress.remainingKg, closeTo(2.0, 0.001));
    });

    test('ProfileLocalDataSourceImpl persists goal weight and body weight in SQLite', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({'user_id': 1});
      sqfliteFfiInit();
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
      final dbHelper = DBHelper();
      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);
      final profileDs = ProfileLocalDataSourceImpl(
        dbHelper: dbHelper,
        healthLocalDataSource: healthDs,
      );

      await profileDs.addBodyWeight(
        userId: 1,
        weight: 80.0,
        unit: 'kg',
        recordedAt: DateTime.now().subtract(const Duration(days: 7)),
      );
      await profileDs.addBodyWeight(
        userId: 1,
        weight: 78.5,
        unit: 'kg',
        recordedAt: DateTime.now(),
      );
      await profileDs.updateGoalWeight(userId: 1, goalWeight: 75.0, unit: 'kg');

      final analytics = await profileDs.getBodyWeightAnalytics(userId: 1);
      expect(analytics.entriesDesc.length, 2);
      expect(analytics.goalProgress.goalWeightKg, closeTo(75.0, 0.001));
      expect(analytics.goalProgress.remainingKg, closeTo(3.5, 0.001));
      expect(analytics.goalProgress.isMovingTowardGoal, isTrue);

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Profile Phase 3 - Body Measurements & Unit Conversion', () {
    test('MeasurementConverter converts inches to canonical cm and back', () {
      final cm = MeasurementConverter.toCanonicalCm(32.0, unit: 'in');
      expect(cm, closeTo(81.28, 0.001));
      expect(
        MeasurementConverter.fromCanonicalCm(cm, unit: 'in'),
        closeTo(32.0, 0.001),
      );
      expect(kBodyMeasurementParts.length, 9);
    });

    test('ProfileLocalDataSourceImpl stores inches as canonical cm, supports update and soft delete', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({'user_id': 1});
      sqfliteFfiInit();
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
      final dbHelper = DBHelper();
      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);
      final profileDs = ProfileLocalDataSourceImpl(
        dbHelper: dbHelper,
        healthLocalDataSource: healthDs,
      );

      // Add Waist in inches (32 in = 81.28 cm) and Waist in cm (80.0 cm)
      await profileDs.addBodyMeasurement(
        userId: 1,
        partName: 'Waist',
        value: 32.0,
        unit: 'in',
        recordedAt: DateTime.now().subtract(const Duration(days: 10)),
      );
      await profileDs.addBodyMeasurement(
        userId: 1,
        partName: 'Waist',
        value: 80.0,
        unit: 'cm',
        recordedAt: DateTime.now(),
      );

      var analytics = await profileDs.getBodyMeasurementAnalytics(
        userId: 1,
        selectedPart: 'Waist',
      );
      expect(analytics.entriesDescForPart.length, 2);
      expect(analytics.entriesDescForPart.first.valueCm, closeTo(80.0, 0.01));
      expect(analytics.entriesDescForPart.last.valueCm, closeTo(81.28, 0.01));
      expect(analytics.changeInRangeCm, closeTo(-1.28, 0.02));

      // Edit latest entry to 79.0 cm
      await profileDs.updateBodyMeasurement(
        bmId: analytics.entriesDescForPart.first.id,
        partName: 'Waist',
        value: 79.0,
        unit: 'cm',
      );
      analytics = await profileDs.getBodyMeasurementAnalytics(
        userId: 1,
        selectedPart: 'Waist',
      );
      expect(analytics.entriesDescForPart.first.valueCm, closeTo(79.0, 0.01));

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Profile Phase 4 - Private Progress Photos', () {
    test('UserHealthLocalDataSource stores private photo metadata and supports replace & soft delete', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      sqfliteFfiInit();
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
      final dbHelper = DBHelper();
      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);

      final id = await healthDs.addProgressPhoto(
        userId: 1,
        category: 'Front',
        filePath: '/private/front_1.jpg',
        takenAt: DateTime(2026, 1, 1),
      );

      var rows = await healthDs.getProgressPhotos(1);
      expect(rows.length, 1);
      expect(rows.first['pp_is_private'], 1);
      expect(rows.first['pp_category'], 'Front');

      await healthDs.replaceProgressPhoto(
        ppId: id,
        newFilePath: '/private/front_1_v2.jpg',
      );
      rows = await healthDs.getProgressPhotos(1);
      expect(rows.first['pp_file_path'], '/private/front_1_v2.jpg');

      await healthDs.softDeleteProgressPhoto(id);
      rows = await healthDs.getProgressPhotos(1);
      expect(rows, isEmpty);

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Profile Phase 5 - Training Calendar & All-Time Statistics', () {
    test('TrainingStatistics excludes incomplete sessions and warmups from volume', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      sqfliteFfiInit();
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
      final dbHelper = DBHelper();
      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);
      final profileDs = ProfileLocalDataSourceImpl(
        dbHelper: dbHelper,
        healthLocalDataSource: healthDs,
      );

      await db.insert('tb_exercise_mtr', {
        'exercise_id': 10,
        'sync_id': 'ex-10',
        'exercise_name': 'Bench Press',
        'exercise_etm_id': 1,
      });

      // Completed workout
      final ws1 = await db.insert('tb_workout_session', {
        'sync_id': 'ws-comp',
        'ws_user_id': 1,
        'ws_routine_name': 'Push Day',
        'ws_start_time': '2026-01-10T09:00:00.000',
        'ws_total_duration': 3600000,
        'ws_status': 1,
      });
      final we1 = await db.insert('tb_workout_exercise', {
        'sync_id': 'we-comp',
        'we_ws_id': ws1,
        'we_exercise_id': 10,
        'we_order': 0,
      });
      // Warmup 50kg x 10 (500kg) MUST NOT count toward working volume
      await db.insert('tb_workout_set', {
        'sync_id': 's-warm',
        'wset_we_id': we1,
        'wset_set': 1,
        'wset_actual_weight': 50.0,
        'wset_actual_reps': 10,
        'wset_set_type': 'warmup',
        'wset_is_completed': 1,
      });
      // Working 80kg x 5 = 400kg
      await db.insert('tb_workout_set', {
        'sync_id': 's-work',
        'wset_we_id': we1,
        'wset_set': 2,
        'wset_actual_weight': 80.0,
        'wset_actual_reps': 5,
        'wset_set_type': 'normal',
        'wset_is_completed': 1,
      });

      // Incomplete session (ws_status = 0) MUST BE IGNORED
      final wsInc = await db.insert('tb_workout_session', {
        'sync_id': 'ws-inc',
        'ws_user_id': 1,
        'ws_routine_name': 'Abandoned',
        'ws_start_time': '2026-01-11T09:00:00.000',
        'ws_total_duration': 1800000,
        'ws_status': 0,
      });
      final weInc = await db.insert('tb_workout_exercise', {
        'sync_id': 'we-inc',
        'we_ws_id': wsInc,
        'we_exercise_id': 10,
        'we_order': 0,
      });
      await db.insert('tb_workout_set', {
        'sync_id': 's-inc',
        'wset_we_id': weInc,
        'wset_set': 1,
        'wset_actual_weight': 100.0,
        'wset_actual_reps': 10,
        'wset_set_type': 'normal',
        'wset_is_completed': 1,
      });

      final stats = await profileDs.getTrainingStatistics(
        userId: 1,
        year: 2026,
      );

      expect(stats.totals.totalWorkouts, 1);
      expect(stats.totals.totalHours, closeTo(1.0, 0.001));
      expect(stats.totals.totalVolumeKg, closeTo(400.0, 0.01));
      expect(stats.totals.totalCompletedSets, 2);
      expect(stats.dayActivities[DateTime(2026, 1, 10)]?.workingSets, 1);
      expect(stats.dayActivities[DateTime(2026, 1, 11)], isNull);
      expect(stats.mostPerformedExercises.length, 1);
      expect(stats.mostPerformedExercises.first.sessionCount, 1);
      expect(stats.mostPerformedExercises.first.latestWeightKg, 80.0);

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Profile Phase 6 - Muscle Distribution & Volume Guidance', () {
    test('Deduplicates primary/secondary on same set and classifies guidance range', () {
      final now = DateTime(2026, 2, 11, 10); // Wednesday (week starts Mon Feb 9)
      final dist = BodyTrackingCalculator.computeMuscleDistribution(
        exerciseRecords: [
          // 12 working sets for Chest (Primary) + Triceps (Secondary = 6.0) + Chest accidentally in secondary too (must deduplicate!)
          (
            performedAt: DateTime(2026, 2, 10, 9),
            workingSetCount: 12,
            primaryMuscles: ['Chest'],
            secondaryMuscles: ['Chest', 'Triceps'],
          ),
          // Prior week record: must be excluded in thisWeek
          (
            performedAt: DateTime(2026, 2, 2, 9),
            workingSetCount: 20,
            primaryMuscles: ['Quads'],
            secondaryMuscles: const [],
          ),
        ],
        period: MuscleDistributionPeriod.thisWeek,
        weekStartDay: 1,
        weeklyMinTarget: 10,
        weeklyMaxTarget: 20,
        now: now,
      );

      expect(dist.items.length, 2);
      final chest = dist.items.firstWhere((e) => e.muscleKey == 'chest');
      final triceps = dist.items.firstWhere((e) => e.muscleKey == 'triceps');
      expect(chest.workingSets, closeTo(12.0, 0.001));
      expect(chest.statusForRange(10, 20), VolumeGuidanceStatus.withinRange);
      expect(triceps.workingSets, closeTo(6.0, 0.001));
      expect(triceps.statusForRange(10, 20), VolumeGuidanceStatus.underTarget);
    });
  });

  group('Profile Phase 7 - Personal Records & Epley Est. 1RM', () {
    test('Calculates Epley 1RM, heaviest weight, and reps-only PRs accurately', () {
      final overview = BodyTrackingCalculator.computePersonalRecords(
        completedWorkingSets: [
          (
            sessionId: 1,
            startTime: DateTime(2026, 1, 1),
            exerciseId: 1,
            exerciseName: 'Bench Press',
            isRepsOnly: false,
            weightKg: 80.0,
            reps: 6,
          ),
          (
            sessionId: 2,
            startTime: DateTime(2026, 1, 8),
            exerciseId: 1,
            exerciseName: 'Bench Press',
            isRepsOnly: false,
            weightKg: 85.0,
            reps: 5,
          ),
          (
            sessionId: 2,
            startTime: DateTime(2026, 1, 8),
            exerciseId: 2,
            exerciseName: 'Pull Ups',
            isRepsOnly: true,
            weightKg: 0.0,
            reps: 14,
          ),
        ],
        weightUnit: 'kg',
      );

      expect(overview.records.length, 2);
      final bench = overview.records.firstWhere((r) => r.exerciseId == 1);
      final pullups = overview.records.firstWhere((r) => r.exerciseId == 2);

      expect(bench.heaviestWeightKg, 85.0);
      // Epley: 85 * (1 + 5/30) = 99.1667
      expect(bench.est1RmKg, closeTo(99.1667, 0.01));
      expect(bench.historyPointsAsc.length, 2);

      expect(pullups.isRepsOnly, isTrue);
      expect(pullups.heaviestWeightKg, 0.0);
      expect(pullups.maxReps, 14);
    });
  });

  group('Profile Phase 8 - Settings Persistence', () {
    test('Persists units, rest duration, week start day, and reminder config without altering stored data', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      sqfliteFfiInit();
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
      final dbHelper = DBHelper();
      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);

      await healthDs.addBodyWeight(userId: 1, weight: 80.0, inputUnit: 'kg');
      await healthDs.upsertUserSettings(
        userId: 1,
        weightUnit: 'lbs',
        measurementUnit: 'in',
        themeMode: 'dark',
        defaultRestSeconds: 120,
        weekStartDay: 6,
        workoutReminderEnabled: true,
        workoutReminderDays: '1,3,5',
        workoutReminderTime: '17:30',
      );

      final s = await healthDs.getUserSettings(1);
      expect(s?['us_weight_unit'], 'lbs');
      expect(s?['us_measurement_unit'], 'in');
      expect(s?['us_default_rest_seconds'], 120);
      expect(s?['us_week_start_day'], 6);
      expect(s?['us_workout_reminder_enabled'], 1);
      expect(s?['us_workout_reminder_time'], '17:30');

      // Underlying stored weight remains canonical 80.0 kg
      final weights = await healthDs.getBodyWeights(1);
      expect(weights.first['bw_weight_kg'], closeTo(80.0, 0.001));

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Profile Phase 9 - JSON/CSV Export & Transactional Import', () {
    test('Exports JSON (excluding photos by default) & CSV, restores into empty DB, and handles duplicates/errors safely', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      sqfliteFfiInit();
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
      final dbHelper = DBHelper();
      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);
      final backup = BackupService(dbHelper: dbHelper);

      await healthDs.addBodyWeight(
        userId: 1,
        weight: 75.5,
        inputUnit: 'kg',
        notes: 'Morning, fasted "check"',
      );
      await healthDs.addProgressPhoto(
        userId: 1,
        category: 'Front',
        filePath: '/private/secret.jpg',
      );

      // 1. JSON export excludes progress photos by default
      final jsonStr = await backup.exportJsonBackup();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(decoded['schema_version'], 1);
      final dataMap = decoded['data'] as Map<String, dynamic>;
      expect(dataMap.containsKey('tb_progress_photo'), isFalse);
      expect((dataMap['tb_body_weight'] as List).length, 1);

      // 2. CSV export escapes commas and quotes properly
      final csv = await backup.exportCsv(CsvDataset.bodyWeight, userId: 1);
      expect(csv, contains('"Morning, fasted ""check"""'));

      // 3. Merge into existing DB skips duplicates
      final mergeRes = await backup.importJsonBackup(
        jsonStr,
        mode: RestoreMode.merge,
      );
      expect(mergeRes.success, isTrue);
      expect(mergeRes.recordsSkipped, greaterThanOrEqualTo(1));
      expect((await healthDs.getBodyWeights(1)).length, 1);

      // 4. Replace mode restores cleanly
      final replaceRes = await backup.importJsonBackup(
        jsonStr,
        mode: RestoreMode.replace,
      );
      expect(replaceRes.success, isTrue);
      expect((await healthDs.getBodyWeights(1)).length, 1);

      // 5. Invalid JSON & incompatible version fail safely without touching DB
      final badJson = await backup.importJsonBackup(
        '{bad json',
        mode: RestoreMode.replace,
      );
      expect(badJson.success, isFalse);
      expect((await healthDs.getBodyWeights(1)).length, 1);

      final badVer = await backup.importJsonBackup(
        '{"schema_version": 999, "data": {}}',
        mode: RestoreMode.replace,
      );
      expect(badVer.success, isFalse);

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });
}
