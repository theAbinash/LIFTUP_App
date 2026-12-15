import 'dart:io';

import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/database/user_health_local_data_source.dart';
import 'package:liftup/core/utils/measurement_converter.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/home/domain/services/home_analytics_calculator.dart';
import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/domain/entities/progress_photo_entry.dart';
import 'package:liftup/feature/profile/domain/entities/training_statistics.dart';
import 'package:liftup/feature/profile/domain/services/body_tracking_calculator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

abstract class ProfileLocalDataSource {
  Future<BodyWeightAnalytics> getBodyWeightAnalytics({
    required int userId,
    WeightTimeRange range = WeightTimeRange.month,
  });

  Future<void> addBodyWeight({
    required int userId,
    required double weight,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  });

  Future<void> deleteBodyWeight(int bwId);

  Future<void> updateGoalWeight({
    required int userId,
    required double? goalWeight,
    required String unit,
  });

  Future<BodyMeasurementAnalytics> getBodyMeasurementAnalytics({
    required int userId,
    String selectedPart = 'Waist',
    WeightTimeRange range = WeightTimeRange.month,
  });

  Future<void> addBodyMeasurement({
    required int userId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  });

  Future<void> updateBodyMeasurement({
    required int bmId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  });

  Future<void> deleteBodyMeasurement(int bmId);

  Future<List<ProgressPhotoEntry>> getProgressPhotos(int userId);

  Future<void> addProgressPhoto({
    required int userId,
    required String category,
    required String sourceFilePath,
    DateTime? takenAt,
    String? notes,
  });

  Future<void> replaceProgressPhoto({
    required int ppId,
    required String oldFilePath,
    required String newSourceFilePath,
    DateTime? takenAt,
  });

  Future<void> deleteProgressPhoto({
    required int ppId,
    required String filePath,
  });

  Future<TrainingStatistics> getTrainingStatistics({
    required int userId,
    int? year,
  });

  Future<MuscleDistributionAnalytics> getMuscleDistribution({
    required int userId,
    MuscleDistributionPeriod period = MuscleDistributionPeriod.thisWeek,
    int weeklyMinTarget = 10,
    int weeklyMaxTarget = 20,
  });

  Future<PersonalRecordsOverview> getPersonalRecords(int userId);
}

class ProfileLocalDataSourceImpl implements ProfileLocalDataSource {
  final DBHelper dbHelper;
  final UserHealthLocalDataSource healthLocalDataSource;

  ProfileLocalDataSourceImpl({
    required this.dbHelper,
    required this.healthLocalDataSource,
  });

  @override
  Future<BodyWeightAnalytics> getBodyWeightAnalytics({
    required int userId,
    WeightTimeRange range = WeightTimeRange.month,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final settings = await healthLocalDataSource.getUserSettings(effectiveUserId);
    final weightUnit = (settings?['us_weight_unit'] as String?) ?? 'kg';
    final goalWeightKg =
        (settings?['us_goal_weight_kg'] as num?)?.toDouble();

    final rows = await healthLocalDataSource.getBodyWeights(effectiveUserId);
    final entries = <BodyWeightEntry>[];
    for (final r in rows) {
      final recordedAt = DateTime.tryParse(
        (r['bw_recorded_at'] as String?) ?? '',
      );
      final weightKg = (r['bw_weight_kg'] as num?)?.toDouble();
      if (recordedAt == null || weightKg == null) continue;
      entries.add(
        BodyWeightEntry(
          id: (r['bw_id'] as num).toInt(),
          syncId: r['sync_id'] as String?,
          weightKg: weightKg,
          recordedAt: recordedAt,
          notes: r['bw_notes'] as String?,
        ),
      );
    }

    return BodyTrackingCalculator.computeBodyWeightAnalytics(
      entries: entries,
      goalWeightKg: goalWeightKg,
      weightUnit: weightUnit,
      range: range,
    );
  }

  @override
  Future<void> addBodyWeight({
    required int userId,
    required double weight,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    await healthLocalDataSource.addBodyWeight(
      userId: effectiveUserId,
      weight: weight,
      inputUnit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
  }

  @override
  Future<void> deleteBodyWeight(int bwId) async {
    await healthLocalDataSource.softDeleteBodyWeight(bwId);
  }

  @override
  Future<void> updateGoalWeight({
    required int userId,
    required double? goalWeight,
    required String unit,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    await healthLocalDataSource.updateGoalWeight(
      userId: effectiveUserId,
      goalWeight: goalWeight,
      inputUnit: unit,
    );
  }

  @override
  Future<BodyMeasurementAnalytics> getBodyMeasurementAnalytics({
    required int userId,
    String selectedPart = 'Waist',
    WeightTimeRange range = WeightTimeRange.month,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final settings = await healthLocalDataSource.getUserSettings(effectiveUserId);
    final measurementUnit =
        (settings?['us_measurement_unit'] as String?) ?? 'cm';

    final rows = await healthLocalDataSource.getBodyMeasurements(
      effectiveUserId,
    );
    final entries = <BodyMeasurementEntry>[];
    for (final r in rows) {
      final recordedAt = DateTime.tryParse(
        (r['bm_recorded_at'] as String?) ?? '',
      );
      final rawVal = (r['bm_value'] as num?)?.toDouble();
      final rawUnit = (r['bm_unit'] as String?) ?? 'cm';
      final part = (r['bm_part_name'] as String?) ?? '';
      if (recordedAt == null || rawVal == null || part.isEmpty) continue;
      entries.add(
        BodyMeasurementEntry(
          id: (r['bm_id'] as num).toInt(),
          syncId: r['sync_id'] as String?,
          partName: part,
          valueCm: MeasurementConverter.toCanonicalCm(rawVal, unit: rawUnit),
          recordedAt: recordedAt,
          notes: r['bm_notes'] as String?,
        ),
      );
    }

    return BodyTrackingCalculator.computeBodyMeasurementAnalytics(
      entries: entries,
      selectedPart: selectedPart,
      measurementUnit: measurementUnit,
      range: range,
    );
  }

  @override
  Future<void> addBodyMeasurement({
    required int userId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    await healthLocalDataSource.addBodyMeasurement(
      userId: effectiveUserId,
      partName: partName,
      value: value,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
  }

  @override
  Future<void> updateBodyMeasurement({
    required int bmId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    await healthLocalDataSource.updateBodyMeasurement(
      bmId: bmId,
      partName: partName,
      value: value,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
  }

  @override
  Future<void> deleteBodyMeasurement(int bmId) async {
    await healthLocalDataSource.softDeleteBodyMeasurement(bmId);
  }

  Future<String> _copyToPrivatePhotoDir(String sourcePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final privateDir = Directory(p.join(docsDir.path, 'private_progress_photos'));
    if (!await privateDir.exists()) {
      await privateDir.create(recursive: true);
    }
    final ext = p.extension(sourcePath).isNotEmpty
        ? p.extension(sourcePath)
        : '.jpg';
    final destPath = p.join(privateDir.path, '${UuidGenerator.v4()}$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  @override
  Future<List<ProgressPhotoEntry>> getProgressPhotos(int userId) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final rows = await healthLocalDataSource.getProgressPhotos(effectiveUserId);
    final result = <ProgressPhotoEntry>[];
    for (final r in rows) {
      final takenAt = DateTime.tryParse((r['pp_taken_at'] as String?) ?? '');
      final filePath = (r['pp_file_path'] as String?) ?? '';
      if (takenAt == null || filePath.isEmpty) continue;
      result.add(
        ProgressPhotoEntry(
          id: (r['pp_id'] as num).toInt(),
          syncId: r['sync_id'] as String?,
          category: (r['pp_category'] as String?) ?? 'Front',
          filePath: filePath,
          takenAt: takenAt,
          notes: r['pp_notes'] as String?,
          isPrivate: ((r['pp_is_private'] as int?) ?? 1) == 1,
        ),
      );
    }
    return result;
  }

  @override
  Future<void> addProgressPhoto({
    required int userId,
    required String category,
    required String sourceFilePath,
    DateTime? takenAt,
    String? notes,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final privatePath = await _copyToPrivatePhotoDir(sourceFilePath);
    await healthLocalDataSource.addProgressPhoto(
      userId: effectiveUserId,
      category: category,
      filePath: privatePath,
      takenAt: takenAt,
      notes: notes,
    );
  }

  @override
  Future<void> replaceProgressPhoto({
    required int ppId,
    required String oldFilePath,
    required String newSourceFilePath,
    DateTime? takenAt,
  }) async {
    final newPrivatePath = await _copyToPrivatePhotoDir(newSourceFilePath);
    await healthLocalDataSource.replaceProgressPhoto(
      ppId: ppId,
      newFilePath: newPrivatePath,
      takenAt: takenAt,
    );
    try {
      final oldFile = File(oldFilePath);
      if (await oldFile.exists()) {
        await oldFile.delete();
      }
    } catch (_) {}
  }

  @override
  Future<void> deleteProgressPhoto({
    required int ppId,
    required String filePath,
  }) async {
    await healthLocalDataSource.softDeleteProgressPhoto(ppId);
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  @override
  Future<TrainingStatistics> getTrainingStatistics({
    required int userId,
    int? year,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final db = await dbHelper.database;
    final now = DateTime.now();
    final targetYear = year ?? now.year;

    final settings = await healthLocalDataSource.getUserSettings(effectiveUserId);
    final weightUnit = (settings?['us_weight_unit'] as String?) ?? 'kg';
    final weeklyGoal = (settings?['us_weekly_goal'] as int?) ?? 4;
    final weekStartDay = (settings?['us_week_start_day'] as int?) ?? 1;

    // 1. All completed workout sessions with working-set counts & volume
    final sessionRows = await db.rawQuery(
      '''
      SELECT
        ws.ws_id,
        ws.ws_routine_name,
        ws.ws_start_time,
        ws.ws_total_duration,
        COUNT(DISTINCT CASE WHEN we.we_id IS NOT NULL THEN we.we_id END) AS exercise_count,
        COUNT(CASE
          WHEN wset.wset_is_completed = 1 AND we.deleted_at IS NULL AND wset.deleted_at IS NULL
          THEN 1
        END) AS completed_sets,
        COUNT(CASE
          WHEN wset.wset_is_completed = 1
            AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
            AND we.deleted_at IS NULL
            AND wset.deleted_at IS NULL
          THEN 1
        END) AS working_sets,
        COALESCE(SUM(
          CASE
            WHEN wset.wset_is_completed = 1
              AND we.deleted_at IS NULL
              AND wset.deleted_at IS NULL
            THEN COALESCE(wset.wset_actual_reps, 0)
            ELSE 0
          END
        ), 0) AS total_reps,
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

    int totalDurationMs = 0;
    int totalCompletedSets = 0;
    int totalReps = 0;
    double totalVolumeKg = 0.0;
    int totalExercisesPerformed = 0;
    final allTrainingDays = <DateTime>{};
    final yearsSet = <int>{now.year, targetYear};
    final completedForStreak =
        <({DateTime startTime, int durationMs, double volumeKg})>[];
    final dayActivities = <DateTime, CalendarDayActivity>{};
    final sessionsByDate = <DateTime, List<CalendarSessionSummary>>{};

    for (final row in sessionRows) {
      final startTime = DateTime.tryParse(
        (row['ws_start_time'] as String?) ?? '',
      );
      if (startTime == null) continue;
      final durationMs = (row['ws_total_duration'] as num?)?.toInt() ?? 0;
      final exCount = (row['exercise_count'] as num?)?.toInt() ?? 0;
      final compSets = (row['completed_sets'] as num?)?.toInt() ?? 0;
      final workSets = (row['working_sets'] as num?)?.toInt() ?? 0;
      final reps = (row['total_reps'] as num?)?.toInt() ?? 0;
      final volKg = (row['working_volume'] as num?)?.toDouble() ?? 0.0;

      totalDurationMs += durationMs;
      totalCompletedSets += compSets;
      totalReps += reps;
      totalVolumeKg += volKg;
      totalExercisesPerformed += exCount;

      final dayKey = DateTime(startTime.year, startTime.month, startTime.day);
      allTrainingDays.add(dayKey);
      yearsSet.add(startTime.year);
      completedForStreak.add((
        startTime: startTime,
        durationMs: durationMs,
        volumeKg: volKg,
      ));

      if (startTime.year == targetYear) {
        final prev = dayActivities[dayKey];
        dayActivities[dayKey] = CalendarDayActivity(
          date: dayKey,
          workoutCount: (prev?.workoutCount ?? 0) + 1,
          workingSets: (prev?.workingSets ?? 0) + workSets,
        );
        sessionsByDate
            .putIfAbsent(dayKey, () => [])
            .add(
              CalendarSessionSummary(
                sessionId: (row['ws_id'] as num).toInt(),
                routineName: (row['ws_routine_name'] as String?) ?? 'Workout',
                startTime: startTime,
                durationMs: durationMs,
                workingSets: workSets,
                volumeKg: volKg,
              ),
            );
      }
    }

    final weeklyStats = HomeAnalyticsCalculator.computeWeeklyStats(
      completedSessions: completedForStreak,
      weeklyGoal: weeklyGoal,
      weekStartDay: weekStartDay,
      now: now,
    );

    // 2. Most-performed exercises across completed workouts
    final exRows = await db.rawQuery(
      '''
      SELECT
        we.we_exercise_id AS ex_id,
        COALESCE(ex.exercise_name, 'Exercise') AS ex_name,
        COUNT(DISTINCT ws.ws_id) AS session_count,
        COUNT(CASE
          WHEN wset.wset_is_completed = 1 AND wset.deleted_at IS NULL
          THEN 1
        END) AS total_completed_sets
      FROM tb_workout_exercise we
      INNER JOIN tb_workout_session ws
        ON ws.ws_id = we.we_ws_id
        AND ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
      LEFT JOIN tb_exercise_mtr ex
        ON ex.exercise_id = we.we_exercise_id
      LEFT JOIN tb_workout_set wset
        ON wset.wset_we_id = we.we_id AND wset.deleted_at IS NULL
      WHERE we.deleted_at IS NULL
        AND COALESCE(we.we_is_skipped, 0) = 0
      GROUP BY we.we_exercise_id
      ORDER BY session_count DESC, total_completed_sets DESC
      LIMIT 12
      ''',
      [effectiveUserId],
    );

    // Fetch latest completed set per top exercise
    final mostPerformed = <MostPerformedExercise>[];
    for (final row in exRows) {
      final exId = (row['ex_id'] as num).toInt();
      final latestSetRows = await db.rawQuery(
        '''
        SELECT
          COALESCE(wset.wset_actual_weight, 0) AS w,
          COALESCE(wset.wset_actual_reps, 0) AS r,
          ws.ws_start_time AS dt
        FROM tb_workout_set wset
        INNER JOIN tb_workout_exercise we
          ON we.we_id = wset.wset_we_id AND we.deleted_at IS NULL
        INNER JOIN tb_workout_session ws
          ON ws.ws_id = we.we_ws_id
          AND ws.ws_user_id = ?
          AND ws.ws_status = 1
          AND ws.deleted_at IS NULL
        WHERE we.we_exercise_id = ?
          AND wset.deleted_at IS NULL
          AND wset.wset_is_completed = 1
        ORDER BY ws.ws_start_time DESC, ws.ws_id DESC, wset.wset_id DESC
        LIMIT 1
        ''',
        [effectiveUserId, exId],
      );
      double latestW = 0.0;
      int latestR = 0;
      DateTime? latestDt;
      if (latestSetRows.isNotEmpty) {
        latestW = (latestSetRows.first['w'] as num?)?.toDouble() ?? 0.0;
        latestR = (latestSetRows.first['r'] as num?)?.toInt() ?? 0;
        latestDt = DateTime.tryParse(
          (latestSetRows.first['dt'] as String?) ?? '',
        );
      }

      mostPerformed.add(
        MostPerformedExercise(
          exerciseId: exId,
          exerciseName: (row['ex_name'] as String?) ?? 'Exercise',
          sessionCount: (row['session_count'] as num?)?.toInt() ?? 0,
          totalCompletedSets:
              (row['total_completed_sets'] as num?)?.toInt() ?? 0,
          latestWeightKg: latestW,
          latestReps: latestR,
          latestDate: latestDt,
        ),
      );
    }

    final availableYears = yearsSet.toList()..sort((a, b) => b.compareTo(a));

    return TrainingStatistics(
      selectedYear: targetYear,
      availableYears: availableYears,
      totals: AllTimeTrainingTotals(
        totalWorkouts: completedForStreak.length,
        totalDurationMs: totalDurationMs,
        totalCompletedSets: totalCompletedSets,
        totalReps: totalReps,
        totalVolumeKg: totalVolumeKg,
        totalExercisesPerformed: totalExercisesPerformed,
        trainingDays: allTrainingDays.length,
        weeklyStreak: weeklyStats.weekStreak,
        weeklyGoal: weeklyGoal,
        weightUnit: weightUnit,
      ),
      dayActivities: dayActivities,
      sessionsByDate: sessionsByDate,
      mostPerformedExercises: mostPerformed,
    );
  }

  @override
  Future<MuscleDistributionAnalytics> getMuscleDistribution({
    required int userId,
    MuscleDistributionPeriod period = MuscleDistributionPeriod.thisWeek,
    int weeklyMinTarget = 10,
    int weeklyMaxTarget = 20,
  }) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final db = await dbHelper.database;
    final settings = await healthLocalDataSource.getUserSettings(effectiveUserId);
    final weekStartDay = (settings?['us_week_start_day'] as int?) ?? 1;

    // Group completed working sets by workout exercise
    final weRows = await db.rawQuery(
      '''
      SELECT
        we.we_id,
        we.we_exercise_id,
        ws.ws_start_time,
        ex.exercise_primary_muscle,
        ex.exercise_other_muscle,
        COUNT(wset.wset_id) AS working_sets
      FROM tb_workout_exercise we
      INNER JOIN tb_workout_session ws
        ON ws.ws_id = we.we_ws_id
        AND ws.ws_user_id = ?
        AND ws.ws_status = 1
        AND ws.deleted_at IS NULL
      INNER JOIN tb_workout_set wset
        ON wset.wset_we_id = we.we_id
        AND wset.deleted_at IS NULL
        AND wset.wset_is_completed = 1
        AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
      LEFT JOIN tb_exercise_mtr ex
        ON ex.exercise_id = we.we_exercise_id
      WHERE we.deleted_at IS NULL
        AND COALESCE(we.we_is_skipped, 0) = 0
      GROUP BY we.we_id
      ''',
      [effectiveUserId],
    );

    // Load tb_exercise_muscle mappings once
    final emRows = await db.query(
      'tb_exercise_muscle',
      columns: ['em_exercise_id', 'em_muscle_name', 'em_is_primary'],
      where: 'deleted_at IS NULL',
    );
    final primaryByEx = <int, List<String>>{};
    final secondaryByEx = <int, List<String>>{};
    for (final row in emRows) {
      final exId = (row['em_exercise_id'] as num?)?.toInt();
      final name = (row['em_muscle_name'] as String?) ?? '';
      if (exId == null || name.isEmpty) continue;
      if (((row['em_is_primary'] as int?) ?? 1) == 1) {
        primaryByEx.putIfAbsent(exId, () => []).add(name);
      } else {
        secondaryByEx.putIfAbsent(exId, () => []).add(name);
      }
    }

    final records =
        <
          ({
            DateTime performedAt,
            int workingSetCount,
            Iterable<String> primaryMuscles,
            Iterable<String> secondaryMuscles,
          })
        >[];

    for (final row in weRows) {
      final dt = DateTime.tryParse((row['ws_start_time'] as String?) ?? '');
      final exId = (row['we_exercise_id'] as num?)?.toInt();
      final sets = (row['working_sets'] as num?)?.toInt() ?? 0;
      if (dt == null || exId == null || sets <= 0) continue;

      final prim = <String>[...(primaryByEx[exId] ?? const [])];
      final sec = <String>[...(secondaryByEx[exId] ?? const [])];
      if (prim.isEmpty) {
        final colPrim = (row['exercise_primary_muscle'] as String?) ?? '';
        if (colPrim.trim().isNotEmpty) prim.add(colPrim);
      }
      if (sec.isEmpty) {
        final colOther = (row['exercise_other_muscle'] as String?) ?? '';
        if (colOther.trim().isNotEmpty) {
          sec.addAll(colOther.split(',').where((s) => s.trim().isNotEmpty));
        }
      }

      records.add((
        performedAt: dt,
        workingSetCount: sets,
        primaryMuscles: prim,
        secondaryMuscles: sec,
      ));
    }

    return BodyTrackingCalculator.computeMuscleDistribution(
      exerciseRecords: records,
      period: period,
      weekStartDay: weekStartDay,
      weeklyMinTarget: weeklyMinTarget,
      weeklyMaxTarget: weeklyMaxTarget,
    );
  }

  @override
  Future<PersonalRecordsOverview> getPersonalRecords(int userId) async {
    final effectiveUserId = userId <= 0 ? 1 : userId;
    final db = await dbHelper.database;
    final settings = await healthLocalDataSource.getUserSettings(effectiveUserId);
    final weightUnit = (settings?['us_weight_unit'] as String?) ?? 'kg';

    final rows = await db.rawQuery(
      '''
      SELECT
        ws.ws_id,
        ws.ws_start_time,
        we.we_exercise_id AS ex_id,
        COALESCE(ex.exercise_name, 'Exercise') AS ex_name,
        COALESCE(ex.exercise_etm_id, 1) AS etm_id,
        COALESCE(wset.wset_actual_weight, 0) AS w,
        COALESCE(wset.wset_actual_reps, 0) AS r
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

    final sets =
        <
          ({
            int sessionId,
            DateTime startTime,
            int exerciseId,
            String exerciseName,
            bool isRepsOnly,
            double weightKg,
            int reps,
          })
        >[];
    for (final row in rows) {
      final dt = DateTime.tryParse((row['ws_start_time'] as String?) ?? '');
      if (dt == null) continue;
      final etmId = (row['etm_id'] as num?)?.toInt() ?? 1;
      sets.add((
        sessionId: (row['ws_id'] as num).toInt(),
        startTime: dt,
        exerciseId: (row['ex_id'] as num).toInt(),
        exerciseName: (row['ex_name'] as String?) ?? 'Exercise',
        isRepsOnly: etmId == 2,
        weightKg: (row['w'] as num?)?.toDouble() ?? 0.0,
        reps: (row['r'] as num?)?.toInt() ?? 0,
      ));
    }

    return BodyTrackingCalculator.computePersonalRecords(
      completedWorkingSets: sets,
      weightUnit: weightUnit,
    );
  }
}
