import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/home/domain/services/home_analytics_calculator.dart';
import 'package:liftup/feature/workout/data/datasources/local/routine_local_data_source.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';

abstract class HomeLocalDataSource {
  Future<HomeDashboardEntity> getDashboardData(int userId);
  Future<void> updateWeeklySettings({
    required int userId,
    required int weeklyGoal,
    required int weekStartDay,
  });
  Future<void> logBodyWeight({
    required int userId,
    required double weight,
    required String unit,
    DateTime? recordedAt,
  });
  Future<void> dismissComebackPrompt();
}

class HomeLocalDataSourceImpl implements HomeLocalDataSource {
  final DBHelper dbHelper;
  final RoutineRepository routineRepository;
  final RoutineLocalDataSource routineLocalDataSource;
  final UserHealthLocalDataSource healthLocalDataSource;

  HomeLocalDataSourceImpl({
    required this.dbHelper,
    required this.routineRepository,
    required this.routineLocalDataSource,
    required this.healthLocalDataSource,
  });

  @override
  Future<HomeDashboardEntity> getDashboardData(int userId) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final routines = await routineRepository.getRoutineList();
    final activeSession = await routineLocalDataSource
        .getUnfinishedWorkoutSession(effectiveUserId);

    final db = await dbHelper.database;
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = startOfToday.add(const Duration(days: 1));

    final todayRows = await db.query(
      'tb_workout_session',
      columns: ['ws_routine_name'],
      where:
          'ws_user_id = ? AND ws_status = 1 AND deleted_at IS NULL AND ws_start_time >= ? AND ws_start_time < ?',
      whereArgs: [
        effectiveUserId,
        startOfToday.toIso8601String(),
        endOfToday.toIso8601String(),
      ],
      orderBy: 'ws_id DESC',
      limit: 1,
    );

    final completedTodayName = todayRows.isNotEmpty
        ? (todayRows.first['ws_routine_name'] as String? ?? 'Workout')
        : null;

    RoutineEntity? nextRoutine;
    int estimatedMinutes = 0;

    if (routines.isNotEmpty && activeSession == null) {
      final lastSessionRows = await db.query(
        'tb_workout_session',
        columns: ['ws_rh_id'],
        where:
            'ws_user_id = ? AND ws_status = 1 AND deleted_at IS NULL AND ws_rh_id IS NOT NULL',
        whereArgs: [effectiveUserId],
        orderBy: 'ws_start_time DESC, ws_id DESC',
        limit: 1,
      );

      if (lastSessionRows.isNotEmpty) {
        final lastRhId = lastSessionRows.first['ws_rh_id'] as int?;
        final idx = routines.indexWhere((r) => r.routineId == lastRhId);
        if (idx >= 0) {
          nextRoutine = routines[(idx + 1) % routines.length];
        } else {
          nextRoutine = routines.first;
        }
      } else {
        nextRoutine = routines.first;
      }

      estimatedMinutes = _estimateDurationMinutes(nextRoutine);
    }

    // Load weekly goal, week-start, and weight display unit settings
    final settings = await healthLocalDataSource.getUserSettings(effectiveUserId);
    final weeklyGoal = (settings?['us_weekly_goal'] as int?) ?? 4;
    final weekStartDay = (settings?['us_week_start_day'] as int?) ?? 1;
    final weightUnit = (settings?['us_weight_unit'] as String?) ?? 'kg';

    // Query all completed sessions & their working-set volume (excluding warm-ups)
    final sessionVolumeRows = await db.rawQuery(
      '''
      SELECT
        ws.ws_id,
        ws.ws_routine_name,
        ws.ws_start_time,
        ws.ws_total_duration,
        COUNT(DISTINCT CASE WHEN we.we_id IS NOT NULL THEN we.we_id END) AS exercise_count,
        COUNT(CASE
          WHEN wset.wset_is_completed = 1
            AND we.deleted_at IS NULL
            AND wset.deleted_at IS NULL
          THEN 1
        END) AS completed_set_count,
        COALESCE(SUM(
          CASE
            WHEN wset.wset_is_completed = 1
              AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
              AND wset.wset_actual_weight > 0
              AND wset.wset_actual_reps > 0
              AND we.deleted_at IS NULL
              AND wset.deleted_at IS NULL
            THEN wset.wset_actual_weight * wset.wset_actual_reps
            ELSE 0
          END
        ), 0) AS working_volume
      FROM tb_workout_session ws
      LEFT JOIN tb_workout_exercise we
        ON we.we_ws_id = ws.ws_id AND we.deleted_at IS NULL AND COALESCE(we.we_is_skipped, 0) = 0
      LEFT JOIN tb_workout_set wset
        ON wset.wset_we_id = we.we_id AND wset.deleted_at IS NULL
      WHERE ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
      GROUP BY ws.ws_id
      ORDER BY ws.ws_start_time DESC, ws.ws_id DESC
      ''',
      [effectiveUserId],
    );

    final completedSessions =
        <({DateTime startTime, int durationMs, double volumeKg})>[];
    final recentSessionHeaders =
        <
          ({
            int id,
            String routineName,
            DateTime startTime,
            int durationMs,
            int exerciseCount,
            int completedSetCount,
            double volumeKg,
          })
        >[];

    for (final row in sessionVolumeRows) {
      final startTime = DateTime.tryParse(
        (row['ws_start_time'] as String?) ?? '',
      );
      if (startTime == null) continue;
      final durationMs = (row['ws_total_duration'] as num?)?.toInt() ?? 0;
      final volumeKg = (row['working_volume'] as num?)?.toDouble() ?? 0.0;

      completedSessions.add((
        startTime: startTime,
        durationMs: durationMs,
        volumeKg: volumeKg,
      ));

      if (recentSessionHeaders.length < 3) {
        recentSessionHeaders.add((
          id: (row['ws_id'] as num).toInt(),
          routineName: (row['ws_routine_name'] as String?) ?? 'Workout',
          startTime: startTime,
          durationMs: durationMs,
          exerciseCount: (row['exercise_count'] as num?)?.toInt() ?? 0,
          completedSetCount:
              (row['completed_set_count'] as num?)?.toInt() ?? 0,
          volumeKg: volumeKg,
        ));
      }
    }

    // Query completed non-warmup sets chronologically for PR detection & highlight
    final workingSetRows = await db.rawQuery(
      '''
      SELECT
        ws.ws_id,
        ws.ws_start_time,
        we.we_exercise_id AS ex_id,
        COALESCE(ex.exercise_name, 'Exercise') AS ex_name,
        CASE
          WHEN ex.exercise_etm_id = 2 THEN 'reps_only'
          ELSE 'weight_reps'
        END AS ex_tracking_type,
        COALESCE(wset.wset_actual_weight, 0) AS actual_weight,
        COALESCE(wset.wset_actual_reps, 0) AS actual_reps
      FROM tb_workout_set wset
      INNER JOIN tb_workout_exercise we
        ON we.we_id = wset.wset_we_id
        AND we.deleted_at IS NULL
        AND COALESCE(we.we_is_skipped, 0) = 0
      INNER JOIN tb_workout_session ws
        ON ws.ws_id = we.we_ws_id
        AND ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
      LEFT JOIN tb_exercise_mtr ex
        ON ex.exercise_id = we.we_exercise_id
      WHERE wset.deleted_at IS NULL
        AND wset.wset_is_completed = 1
        AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
      ORDER BY ws.ws_start_time ASC, ws.ws_id ASC, wset.wset_id ASC
      ''',
      [effectiveUserId],
    );

    final completedWorkingSets =
        <
          ({
            int sessionId,
            DateTime startTime,
            int exerciseId,
            String exerciseName,
            String trackingType,
            double weightKg,
            int reps,
          })
        >[];
    for (final row in workingSetRows) {
      final startTime = DateTime.tryParse(
        (row['ws_start_time'] as String?) ?? '',
      );
      if (startTime == null) continue;
      completedWorkingSets.add((
        sessionId: (row['ws_id'] as num).toInt(),
        startTime: startTime,
        exerciseId: (row['ex_id'] as num).toInt(),
        exerciseName: (row['ex_name'] as String?) ?? 'Exercise',
        trackingType: (row['ex_tracking_type'] as String?) ?? 'weight_reps',
        weightKg: (row['actual_weight'] as num?)?.toDouble() ?? 0.0,
        reps: (row['actual_reps'] as num?)?.toInt() ?? 0,
      ));
    }

    final latestSessionId = recentSessionHeaders.isNotEmpty
        ? recentSessionHeaders.first.id
        : null;
    final prResult = HomeAnalyticsCalculator.computePrHighlights(
      completedWorkingSets: completedWorkingSets,
      latestSessionId: latestSessionId,
    );

    final recentWorkouts = recentSessionHeaders
        .map(
          (h) => RecentWorkoutItem(
            workoutSessionId: h.id,
            routineName: h.routineName,
            startTime: h.startTime,
            durationMs: h.durationMs,
            exerciseCount: h.exerciseCount,
            completedSetCount: h.completedSetCount,
            volumeKg: h.volumeKg,
            prExerciseName: prResult.prExerciseBySessionId[h.id],
          ),
        )
        .toList(growable: false);

    // Query muscle training recency from completed working sets (excluding warm-ups)
    final muscleRows = await db.rawQuery(
      '''
      SELECT DISTINCT
        COALESCE(ws.ws_end_time, ws.ws_start_time) AS trained_at,
        em.em_muscle_name,
        ex.exercise_primary_muscle,
        ex.exercise_other_muscle
      FROM tb_workout_session ws
      INNER JOIN tb_workout_exercise we
        ON we.we_ws_id = ws.ws_id
        AND we.deleted_at IS NULL
        AND COALESCE(we.we_is_skipped, 0) = 0
      INNER JOIN tb_workout_set wset
        ON wset.wset_we_id = we.we_id
        AND wset.deleted_at IS NULL
        AND wset.wset_is_completed = 1
        AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
      LEFT JOIN tb_exercise_mtr ex
        ON ex.exercise_id = we.we_exercise_id
      LEFT JOIN tb_exercise_muscle em
        ON em.em_exercise_id = we.we_exercise_id
        AND em.deleted_at IS NULL
      WHERE ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
      ''',
      [effectiveUserId],
    );

    final muscleTrainEvents =
        <({DateTime trainedAt, Iterable<String> muscleNames})>[];
    for (final row in muscleRows) {
      final trainedAt = DateTime.tryParse(
        (row['trained_at'] as String?) ?? '',
      );
      if (trainedAt == null) continue;
      final names = <String>[];
      final emName = row['em_muscle_name'] as String?;
      if (emName != null && emName.trim().isNotEmpty) {
        names.add(emName);
      }
      final primary = row['exercise_primary_muscle'] as String?;
      if (primary != null && primary.trim().isNotEmpty) {
        names.add(primary);
      }
      final other = row['exercise_other_muscle'] as String?;
      if (other != null && other.trim().isNotEmpty) {
        for (final part in other.split(',')) {
          if (part.trim().isNotEmpty) names.add(part);
        }
      }
      if (names.isNotEmpty) {
        muscleTrainEvents.add((trainedAt: trainedAt, muscleNames: names));
      }
    }

    final muscleRecovery = HomeAnalyticsCalculator.computeMuscleRecovery(
      muscleTrainEvents: muscleTrainEvents,
      now: now,
    );

    final weeklyStats = HomeAnalyticsCalculator.computeWeeklyStats(
      completedSessions: completedSessions,
      weeklyGoal: weeklyGoal,
      weekStartDay: weekStartDay,
    );

    // Load latest & previous body weight (stored in canonical kg)
    final bodyWeights = await healthLocalDataSource.getBodyWeights(
      effectiveUserId,
    );
    double? latestWeightKg;
    double? previousWeightKg;
    DateTime? latestRecordedAt;
    if (bodyWeights.isNotEmpty) {
      latestWeightKg = (bodyWeights.first['bw_weight_kg'] as num?)?.toDouble();
      latestRecordedAt = DateTime.tryParse(
        (bodyWeights.first['bw_recorded_at'] as String?) ?? '',
      );
      if (bodyWeights.length > 1) {
        // Prefer an entry from a prior day if available, otherwise the second latest entry.
        final latestDay = latestRecordedAt != null
            ? DateTime(
                latestRecordedAt.year,
                latestRecordedAt.month,
                latestRecordedAt.day,
              )
            : null;
        Map<String, dynamic>? priorRow;
        if (latestDay != null) {
          for (var i = 1; i < bodyWeights.length; i++) {
            final rowDate = DateTime.tryParse(
              (bodyWeights[i]['bw_recorded_at'] as String?) ?? '',
            );
            if (rowDate != null) {
              final d = DateTime(rowDate.year, rowDate.month, rowDate.day);
              if (d.isBefore(latestDay)) {
                priorRow = bodyWeights[i];
                break;
              }
            }
          }
        }
        priorRow ??= bodyWeights[1];
        previousWeightKg = (priorRow['bw_weight_kg'] as num?)?.toDouble();
      }
    }

    final dismissedAt = await SessionManager.getComebackDismissedAt();
    final lastCompletedAt = completedSessions.isNotEmpty
        ? completedSessions.first.startTime
        : null;
    final comebackPrompt = HomeAnalyticsCalculator.computeComebackPrompt(
      lastCompletedWorkoutAt: lastCompletedAt,
      hasActiveSession: activeSession != null,
      dismissedAt: dismissedAt,
      suggestedRoutine:
          nextRoutine ?? (routines.isNotEmpty ? routines.first : null),
      now: now,
    );

    return HomeDashboardEntity(
      todayWorkout: TodayWorkoutPlan(
        activeSession: activeSession,
        nextRoutine: nextRoutine,
        completedTodayRoutineName: completedTodayName,
        estimatedMinutes: estimatedMinutes,
      ),
      weeklyStats: weeklyStats,
      bodyWeight: BodyWeightSummary(
        latestWeightKg: latestWeightKg,
        previousWeightKg: previousWeightKg,
        latestRecordedAt: latestRecordedAt,
        weightUnit: weightUnit,
      ),
      prHighlight: prResult.prHighlight,
      recentWorkouts: recentWorkouts,
      muscleRecovery: muscleRecovery,
      comebackPrompt: comebackPrompt,
      routines: routines,
    );
  }

  @override
  Future<void> dismissComebackPrompt() async {
    await SessionManager.setComebackDismissedAt(DateTime.now());
  }

  @override
  Future<void> logBodyWeight({
    required int userId,
    required double weight,
    required String unit,
    DateTime? recordedAt,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    await healthLocalDataSource.addBodyWeight(
      userId: effectiveUserId,
      weight: weight,
      inputUnit: unit,
      recordedAt: recordedAt ?? DateTime.now(),
    );
  }

  @override
  Future<void> updateWeeklySettings({
    required int userId,
    required int weeklyGoal,
    required int weekStartDay,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final existing = await healthLocalDataSource.getUserSettings(effectiveUserId);
    await healthLocalDataSource.upsertUserSettings(
      userId: effectiveUserId,
      weightUnit: (existing?['us_weight_unit'] as String?) ?? 'kg',
      distanceUnit: (existing?['us_distance_unit'] as String?) ?? 'km',
      themeMode: (existing?['us_theme_mode'] as String?) ?? 'system',
      notificationsEnabled:
          ((existing?['us_notifications_enabled'] as int?) ?? 1) == 1,
      language: (existing?['us_language'] as String?) ?? 'English',
      defaultRestSeconds:
          (existing?['us_default_rest_seconds'] as int?) ?? 90,
      weeklyGoal: weeklyGoal,
      weekStartDay: weekStartDay,
    );
  }

  int _estimateDurationMinutes(RoutineEntity routine) {
    final exercises = routine.workoutList ?? const [];
    if (exercises.isEmpty) return 30;
    int totalSeconds = 0;
    for (final ex in exercises) {
      final sets = ex.setValueList.length;
      final rest = ex.restTimerEnabled ? (ex.exerciseRestTime ?? 90) : 60;
      totalSeconds += (sets * 45) + (sets > 1 ? (sets - 1) * rest : 0);
    }
    return (totalSeconds / 60).ceil().clamp(10, 180);
  }
}
