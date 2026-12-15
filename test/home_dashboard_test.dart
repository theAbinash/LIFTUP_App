import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/feature/home/data/datasources/home_local_data_source.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/home/domain/services/home_analytics_calculator.dart';
import 'package:liftup/feature/workout/data/datasources/local/routine_local_data_source.dart';
import 'package:liftup/feature/workout/data/repositories/routine_repository_impl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('HomeAnalyticsCalculator - Phase 3 Weekly Goal & Streak', () {
    test('Counts consecutive successful weeks across year boundary without breaking on incomplete current week', () {
      // Now = Wed Jan 7, 2026 (current week starts Mon Jan 5)
      final now = DateTime(2026, 1, 7);

      // Week 1 (Dec 22-28, 2025): 4 workouts -> Successful
      // Week 2 (Dec 29, 2025 - Jan 4, 2026): 4 workouts -> Successful (crosses year!)
      // Current Week (Jan 5-11, 2026): 1 workout so far -> In progress, must NOT break streak
      final sessions = [
        (startTime: DateTime(2025, 12, 22, 9), durationMs: 2400000, volumeKg: 5000.0),
        (startTime: DateTime(2025, 12, 23, 9), durationMs: 2400000, volumeKg: 5000.0),
        (startTime: DateTime(2025, 12, 25, 9), durationMs: 2400000, volumeKg: 5000.0),
        (startTime: DateTime(2025, 12, 27, 9), durationMs: 2400000, volumeKg: 5000.0),

        (startTime: DateTime(2025, 12, 29, 9), durationMs: 2400000, volumeKg: 5000.0),
        (startTime: DateTime(2025, 12, 31, 9), durationMs: 2400000, volumeKg: 5000.0),
        (startTime: DateTime(2026, 1, 2, 9), durationMs: 2400000, volumeKg: 5000.0),
        (startTime: DateTime(2026, 1, 4, 9), durationMs: 2400000, volumeKg: 5000.0),

        (startTime: DateTime(2026, 1, 6, 18), durationMs: 3000000, volumeKg: 4200.0),
      ];

      final stats = HomeAnalyticsCalculator.computeWeeklyStats(
        completedSessions: sessions,
        weeklyGoal: 4,
        weekStartDay: 1,
        now: now,
      );

      expect(stats.completedThisWeek, 1);
      expect(stats.weekStreak, 2); // Both prior weeks met goal=4
      expect(stats.totalDurationThisWeek, const Duration(milliseconds: 3000000));
      expect(stats.totalVolumeKgThisWeek, 4200.0);
      expect(stats.days.length, 7);
      expect(stats.days[0].label, 'Mon');
      expect(stats.days[1].status, WeekDayStatus.trained); // Tue Jan 6
      expect(stats.days[2].isToday, isTrue); // Wed Jan 7
      expect(stats.days[0].status, WeekDayStatus.rest); // Unplanned non-workout day is Rest, not Missed
    });

    test('Missed week breaks weekly streak', () {
      final now = DateTime(2026, 1, 14); // Week starts Mon Jan 12

      final sessions = [
        // Dec 29 week: 4 workouts (Successful, but separated by a missed week)
        (startTime: DateTime(2025, 12, 29, 9), durationMs: 1800000, volumeKg: 1000.0),
        (startTime: DateTime(2025, 12, 30, 9), durationMs: 1800000, volumeKg: 1000.0),
        (startTime: DateTime(2026, 1, 1, 9), durationMs: 1800000, volumeKg: 1000.0),
        (startTime: DateTime(2026, 1, 3, 9), durationMs: 1800000, volumeKg: 1000.0),
        // Jan 5 week: only 2 workouts (Missed goal=4)
        (startTime: DateTime(2026, 1, 5, 9), durationMs: 1800000, volumeKg: 1000.0),
        (startTime: DateTime(2026, 1, 7, 9), durationMs: 1800000, volumeKg: 1000.0),
      ];

      final stats = HomeAnalyticsCalculator.computeWeeklyStats(
        completedSessions: sessions,
        weeklyGoal: 4,
        weekStartDay: 1,
        now: now,
      );

      expect(stats.weekStreak, 0);
    });
  });

  group('Phase 4 - Quick Weight Log', () {
    test('BodyWeightSummary handles empty and delta calculations', () {
      const empty = BodyWeightSummary();
      expect(empty.hasWeight, isFalse);
      expect(empty.deltaKg, isNull);

      const logged = BodyWeightSummary(
        latestWeightKg: 72.5,
        previousWeightKg: 73.0,
        weightUnit: 'kg',
      );
      expect(logged.hasWeight, isTrue);
      expect(logged.deltaKg, closeTo(-0.5, 0.001));
    });

    test('HomeLocalDataSourceImpl stores weight in kg when logged in lbs and computes previous weight', () async {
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
      final routineDs = RoutineLocalDataSourceImpl(dbHelper: dbHelper);
      final routineRepo = RoutineRepositoryImpl(localDataSource: routineDs);
      final homeDs = HomeLocalDataSourceImpl(
        dbHelper: dbHelper,
        routineRepository: routineRepo,
        routineLocalDataSource: routineDs,
        healthLocalDataSource: healthDs,
      );

      // Log yesterday's weight in kg
      await homeDs.logBodyWeight(
        userId: 1,
        weight: 70.0,
        unit: 'kg',
        recordedAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      // Log today's weight in lbs (160 lbs ~= 72.574 kg)
      await homeDs.logBodyWeight(
        userId: 1,
        weight: 160.0,
        unit: 'lbs',
        recordedAt: DateTime.now(),
      );

      final dashboard = await homeDs.getDashboardData(1);
      expect(dashboard.bodyWeight.hasWeight, isTrue);
      expect(dashboard.bodyWeight.latestWeightKg, closeTo(72.574, 0.05));
      expect(dashboard.bodyWeight.previousWeightKg, closeTo(70.0, 0.01));

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Phase 5 - Recent Workouts & PR Highlight', () {
    test('computePrHighlights returns null when empty', () {
      final result = HomeAnalyticsCalculator.computePrHighlights(
        completedWorkingSets: const [],
        latestSessionId: null,
      );
      expect(result.prHighlight, isNull);
      expect(result.prExerciseBySessionId, isEmpty);
    });

    test('computePrHighlights detects new PR in latest session and avoids duplicates', () {
      final result = HomeAnalyticsCalculator.computePrHighlights(
        completedWorkingSets: [
          (
            sessionId: 1,
            startTime: DateTime(2026, 1, 1, 9),
            exerciseId: 10,
            exerciseName: 'Bench Press',
            trackingType: 'weight_reps',
            weightKg: 60.0,
            reps: 8,
          ),
          (
            sessionId: 2,
            startTime: DateTime(2026, 1, 5, 9),
            exerciseId: 10,
            exerciseName: 'Bench Press',
            trackingType: 'weight_reps',
            weightKg: 70.0,
            reps: 6,
          ),
          (
            sessionId: 2,
            startTime: DateTime(2026, 1, 5, 9),
            exerciseId: 10,
            exerciseName: 'Bench Press',
            trackingType: 'weight_reps',
            weightKg: 72.5,
            reps: 5,
          ),
        ],
        latestSessionId: 2,
      );

      expect(result.prExerciseBySessionId[1], isNull);
      expect(result.prExerciseBySessionId[2], 'Bench Press');
      expect(result.prHighlight, isNotNull);
      expect(result.prHighlight!.exerciseName, 'Bench Press');
      expect(result.prHighlight!.weightKg, 72.5);
      expect(result.prHighlight!.reps, 5);
      expect(result.prHighlight!.isNewFromLatestSession, isTrue);
    });

    test('HomeLocalDataSourceImpl excludes warmup sets from PRs and limits recentWorkouts to 3', () async {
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

      // Seed 1 exercise
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 100,
        'sync_id': 'ex-100',
        'exercise_name': 'Squat',
        'exercise_etm_id': 1,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      // Seed 4 completed sessions; session 4 has a heavy warmup that MUST NOT count as PR
      for (int i = 1; i <= 4; i++) {
        final wsId = await db.insert('tb_workout_session', {
          'sync_id': 'ws-$i',
          'ws_user_id': 1,
          'ws_routine_name': 'Leg Day $i',
          'ws_start_time': DateTime(2026, 1, i, 10).toIso8601String(),
          'ws_total_duration': 2400000,
          'ws_status': 1,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
        final weId = await db.insert('tb_workout_exercise', {
          'sync_id': 'we-$i',
          'we_ws_id': wsId,
          'we_exercise_id': 100,
          'we_order': 0,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
        // Working set: 80 kg in session 1, 90 kg in session 2, 80 kg in 3 & 4
        await db.insert('tb_workout_set', {
          'sync_id': 'wset-work-$i',
          'wset_we_id': weId,
          'wset_set': 1,
          'wset_actual_weight': i == 2 ? 90.0 : 80.0,
          'wset_actual_reps': 5,
          'wset_set_type': 'normal',
          'wset_is_completed': 1,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
        if (i == 4) {
          // Warmup set at 150 kg must be ignored!
          await db.insert('tb_workout_set', {
            'sync_id': 'wset-warm-$i',
            'wset_we_id': weId,
            'wset_set': 0,
            'wset_actual_weight': 150.0,
            'wset_actual_reps': 3,
            'wset_set_type': 'warmup',
            'wset_is_completed': 1,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          });
        }
      }

      final healthDs = UserHealthLocalDataSource(dbHelper: dbHelper);
      final routineDs = RoutineLocalDataSourceImpl(dbHelper: dbHelper);
      final routineRepo = RoutineRepositoryImpl(localDataSource: routineDs);
      final homeDs = HomeLocalDataSourceImpl(
        dbHelper: dbHelper,
        routineRepository: routineRepo,
        routineLocalDataSource: routineDs,
        healthLocalDataSource: healthDs,
      );

      final dashboard = await homeDs.getDashboardData(1);
      expect(dashboard.recentWorkouts.length, 3);
      expect(dashboard.recentWorkouts.first.routineName, 'Leg Day 4');
      expect(dashboard.prHighlight, isNotNull);
      expect(dashboard.prHighlight!.weightKg, 90.0);
      expect(dashboard.prHighlight!.isNewFromLatestSession, isFalse);

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });

  group('Phase 6 - Muscle Recovery Map', () {
    test('computeMuscleRecovery returns all fresh when history is empty', () {
      final result = HomeAnalyticsCalculator.computeMuscleRecovery(
        muscleTrainEvents: const [],
        now: DateTime(2026, 1, 10, 12),
      );
      expect(result.length, 14);
      expect(result.every((m) => m.state == MuscleRecencyState.fresh), isTrue);
      expect(result.every((m) => m.lastTrainedAt == null), isTrue);
    });

    test('computeMuscleRecovery classifies <24h, <48h, and >48h accurately and deduplicates', () {
      final now = DateTime(2026, 1, 10, 12);
      final result = HomeAnalyticsCalculator.computeMuscleRecovery(
        muscleTrainEvents: [
          // Chest trained 10h ago AND 60h ago -> should use most recent (within24h)
          (
            trainedAt: now.subtract(const Duration(hours: 60)),
            muscleNames: ['Chest', 'Chest'],
          ),
          (
            trainedAt: now.subtract(const Duration(hours: 10)),
            muscleNames: ['Chest', 'Triceps'],
          ),
          // Lats trained 36h ago -> within48h
          (
            trainedAt: now.subtract(const Duration(hours: 36)),
            muscleNames: ['Lats'],
          ),
          // Quads trained 72h ago -> fresh
          (
            trainedAt: now.subtract(const Duration(hours: 72)),
            muscleNames: ['Quadriceps'],
          ),
        ],
        now: now,
      );

      final chest = result.firstWhere((m) => m.muscleKey == 'chest');
      final triceps = result.firstWhere((m) => m.muscleKey == 'triceps');
      final lats = result.firstWhere((m) => m.muscleKey == 'lats');
      final quads = result.firstWhere((m) => m.muscleKey == 'quads');

      expect(chest.state, MuscleRecencyState.within24h);
      expect(triceps.state, MuscleRecencyState.within24h);
      expect(lats.state, MuscleRecencyState.within48h);
      expect(quads.state, MuscleRecencyState.fresh);
    });
  });

  group('Phase 7 - Comeback Prompt', () {
    test('Shows firstWorkout prompt when user has zero completed workouts and has not dismissed', () {
      final prompt = HomeAnalyticsCalculator.computeComebackPrompt(
        lastCompletedWorkoutAt: null,
        hasActiveSession: false,
        dismissedAt: null,
        now: DateTime(2026, 2, 1),
      );
      expect(prompt.isVisible, isTrue);
      expect(prompt.type, ComebackPromptType.firstWorkout);
    });

    test('Shows inactiveReturn prompt after 7+ days and hides after dismissal within 7 days', () {
      final now = DateTime(2026, 2, 15, 10);
      final prompt = HomeAnalyticsCalculator.computeComebackPrompt(
        lastCompletedWorkoutAt: DateTime(2026, 2, 5, 10),
        hasActiveSession: false,
        dismissedAt: null,
        now: now,
      );
      expect(prompt.isVisible, isTrue);
      expect(prompt.type, ComebackPromptType.inactiveReturn);
      expect(prompt.daysSinceLastWorkout, 10);

      final dismissedPrompt = HomeAnalyticsCalculator.computeComebackPrompt(
        lastCompletedWorkoutAt: DateTime(2026, 2, 5, 10),
        hasActiveSession: false,
        dismissedAt: DateTime(2026, 2, 14, 10),
        now: now,
      );
      expect(dismissedPrompt.isVisible, isFalse);

      final recentWorkoutPrompt = HomeAnalyticsCalculator.computeComebackPrompt(
        lastCompletedWorkoutAt: DateTime(2026, 2, 12, 10),
        hasActiveSession: false,
        dismissedAt: null,
        now: now,
      );
      expect(recentWorkoutPrompt.isVisible, isFalse);
    });
  });

  group('Phase 8 - End-to-End SQLite User Scenarios', () {
    Future<Database> openFreshDb() async {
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
      return db;
    }

    test('New User: empty routines, workouts, body weight, PRs, all muscles fresh', () async {
      final db = await openFreshDb();
      final dbHelper = DBHelper();
      final homeDs = HomeLocalDataSourceImpl(
        dbHelper: dbHelper,
        routineRepository: RoutineRepositoryImpl(
          localDataSource: RoutineLocalDataSourceImpl(dbHelper: dbHelper),
        ),
        routineLocalDataSource: RoutineLocalDataSourceImpl(dbHelper: dbHelper),
        healthLocalDataSource: UserHealthLocalDataSource(dbHelper: dbHelper),
      );

      final dashboard = await homeDs.getDashboardData(1);
      expect(dashboard.todayWorkout.hasActiveSession, isFalse);
      expect(dashboard.todayWorkout.hasNextRoutine, isFalse);
      expect(dashboard.weeklyStats.completedThisWeek, 0);
      expect(dashboard.weeklyStats.weekStreak, 0);
      expect(dashboard.bodyWeight.hasWeight, isFalse);
      expect(dashboard.prHighlight, isNull);
      expect(dashboard.recentWorkouts, isEmpty);
      expect(
        dashboard.muscleRecovery
            .every((m) => m.state == MuscleRecencyState.fresh),
        isTrue,
      );
      expect(dashboard.comebackPrompt.type, ComebackPromptType.firstWorkout);

      await db.close();
      DBHelper.setTestDatabase(null);
    });

    test('Advanced User: supersets, warmup + drop sets, reps-only + weight sets, muscle recovery & PRs', () async {
      final db = await openFreshDb();
      final dbHelper = DBHelper();
      final now = DateTime.now();

      // Exercises: 1 = Bench Press (weight_reps), 2 = Pull Ups (reps_only)
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 1,
        'sync_id': 'ex-1',
        'exercise_name': 'Bench Press',
        'exercise_etm_id': 1,
        'exercise_primary_muscle': 'Chest',
        'exercise_other_muscle': 'Triceps, Shoulders',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
      await db.insert('tb_exercise_mtr', {
        'exercise_id': 2,
        'sync_id': 'ex-2',
        'exercise_name': 'Pull Ups',
        'exercise_etm_id': 2,
        'exercise_primary_muscle': 'Lats',
        'exercise_other_muscle': 'Biceps',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });

      // Session 1 (3 days ago): Bench 70kg x 8, Pull Ups 8 reps
      final ws1 = await db.insert('tb_workout_session', {
        'sync_id': 'ws-adv-1',
        'ws_user_id': 1,
        'ws_routine_name': 'Upper A',
        'ws_start_time': now.subtract(const Duration(days: 3)).toIso8601String(),
        'ws_end_time': now.subtract(const Duration(days: 3)).add(const Duration(minutes: 45)).toIso8601String(),
        'ws_total_duration': 2700000,
        'ws_status': 1,
      });
      final we1a = await db.insert('tb_workout_exercise', {
        'sync_id': 'we-1a',
        'we_ws_id': ws1,
        'we_exercise_id': 1,
        'we_order': 0,
        'we_superset_group': 1,
      });
      await db.insert('tb_workout_set', {
        'sync_id': 'wset-1a',
        'wset_we_id': we1a,
        'wset_set': 1,
        'wset_actual_weight': 70.0,
        'wset_actual_reps': 8,
        'wset_set_type': 'normal',
        'wset_is_completed': 1,
      });

      // Session 2 (4 hours ago): Bench warmup 95kg (ignored) + drop set 80kg x 6 (counts as PR & volume)
      final ws2 = await db.insert('tb_workout_session', {
        'sync_id': 'ws-adv-2',
        'ws_user_id': 1,
        'ws_routine_name': 'Upper B',
        'ws_start_time': now.subtract(const Duration(hours: 5)).toIso8601String(),
        'ws_end_time': now.subtract(const Duration(hours: 4)).toIso8601String(),
        'ws_total_duration': 3600000,
        'ws_status': 1,
      });
      final we2a = await db.insert('tb_workout_exercise', {
        'sync_id': 'we-2a',
        'we_ws_id': ws2,
        'we_exercise_id': 1,
        'we_order': 0,
        'we_superset_group': 1,
      });
      await db.insert('tb_workout_set', {
        'sync_id': 'wset-2a-warm',
        'wset_we_id': we2a,
        'wset_set': 1,
        'wset_actual_weight': 95.0,
        'wset_actual_reps': 2,
        'wset_set_type': 'warmup',
        'wset_is_completed': 1,
      });
      await db.insert('tb_workout_set', {
        'sync_id': 'wset-2a-drop',
        'wset_we_id': we2a,
        'wset_set': 2,
        'wset_actual_weight': 80.0,
        'wset_actual_reps': 6,
        'wset_set_type': 'drop',
        'wset_is_completed': 1,
      });
      final we2b = await db.insert('tb_workout_exercise', {
        'sync_id': 'we-2b',
        'we_ws_id': ws2,
        'we_exercise_id': 2,
        'we_order': 1,
        'we_superset_group': 1,
      });
      await db.insert('tb_workout_set', {
        'sync_id': 'wset-2b-1',
        'wset_we_id': we2b,
        'wset_set': 1,
        'wset_actual_weight': 0.0,
        'wset_actual_reps': 12,
        'wset_set_type': 'normal',
        'wset_is_completed': 1,
      });

      final homeDs = HomeLocalDataSourceImpl(
        dbHelper: dbHelper,
        routineRepository: RoutineRepositoryImpl(
          localDataSource: RoutineLocalDataSourceImpl(dbHelper: dbHelper),
        ),
        routineLocalDataSource: RoutineLocalDataSourceImpl(dbHelper: dbHelper),
        healthLocalDataSource: UserHealthLocalDataSource(dbHelper: dbHelper),
      );

      final dashboard = await homeDs.getDashboardData(1);
      expect(dashboard.recentWorkouts.length, 2);
      expect(dashboard.prHighlight, isNotNull);
      expect(dashboard.prHighlight!.exerciseName, 'Bench Press');
      expect(dashboard.prHighlight!.weightKg, 80.0); // 95kg warmup excluded
      expect(dashboard.prHighlight!.isNewFromLatestSession, isTrue);

      final chest = dashboard.muscleRecovery.firstWhere((m) => m.muscleKey == 'chest');
      final lats = dashboard.muscleRecovery.firstWhere((m) => m.muscleKey == 'lats');
      expect(chest.state, MuscleRecencyState.within24h);
      expect(lats.state, MuscleRecencyState.within24h);
      expect(dashboard.comebackPrompt.isVisible, isFalse);

      await db.close();
      DBHelper.setTestDatabase(null);
    });
  });
}
