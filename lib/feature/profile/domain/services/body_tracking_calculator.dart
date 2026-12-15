import 'package:liftup/feature/home/domain/services/home_analytics_calculator.dart';
import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';

class BodyTrackingCalculator {
  BodyTrackingCalculator._();

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Computes a 7-day moving average at [targetDay] using only actual recorded
  /// measurements within `[targetDay - 6 days, targetDay]`.
  /// Missing days are ignored (no artificial measurements are synthesized).
  static double computeMovingAverage7d(
    List<BodyWeightEntry> sortedAsc,
    DateTime targetDay,
  ) {
    final endDay = _dayOnly(targetDay);
    final startDay = endDay.subtract(const Duration(days: 6));

    double sum = 0;
    int count = 0;
    for (final entry in sortedAsc) {
      final d = _dayOnly(entry.recordedAt);
      if (!d.isBefore(startDay) && !d.isAfter(endDay)) {
        sum += entry.weightKg;
        count++;
      }
    }
    return count == 0 ? 0.0 : sum / count;
  }

  static BodyWeightAnalytics computeBodyWeightAnalytics({
    required List<BodyWeightEntry> entries,
    required double? goalWeightKg,
    required String weightUnit,
    WeightTimeRange range = WeightTimeRange.month,
    DateTime? now,
  }) {
    if (entries.isEmpty) {
      return BodyWeightAnalytics(
        entriesDesc: const [],
        chartPoints: const [],
        goalProgress: GoalWeightProgress(goalWeightKg: goalWeightKg),
        weightUnit: weightUnit,
        range: range,
      );
    }

    final referenceNow = now ?? DateTime.now();
    final sortedAsc = List<BodyWeightEntry>.from(entries)
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final sortedDesc = sortedAsc.reversed.toList(growable: false);

    // Aggregate multiple same-day entries into one daily average point so the
    // chart stays clean without synthesizing missing days.
    final dailyBuckets = <DateTime, List<double>>{};
    for (final e in sortedAsc) {
      final day = _dayOnly(e.recordedAt);
      dailyBuckets.putIfAbsent(day, () => []).add(e.weightKg);
    }
    final dailyPointsAsc = dailyBuckets.entries
        .map((e) {
          final avg = e.value.reduce((a, b) => a + b) / e.value.length;
          return (day: e.key, rawWeightKg: avg);
        })
        .toList()
      ..sort((a, b) => a.day.compareTo(b.day));

    final cutoff = switch (range) {
      WeightTimeRange.week => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 6)),
      WeightTimeRange.month => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 29)),
      WeightTimeRange.threeMonths => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 89)),
      WeightTimeRange.sixMonths => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 179)),
      WeightTimeRange.year => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 364)),
      WeightTimeRange.all => null,
    };

    final chartPoints = <BodyWeightChartPoint>[];
    double? minKg;
    double? maxKg;

    for (final dp in dailyPointsAsc) {
      if (cutoff != null && dp.day.isBefore(cutoff)) continue;
      final ma7 = computeMovingAverage7d(sortedAsc, dp.day);
      chartPoints.add(
        BodyWeightChartPoint(
          date: dp.day,
          rawWeightKg: dp.rawWeightKg,
          movingAvg7dKg: ma7,
        ),
      );
      if (minKg == null || dp.rawWeightKg < minKg) minKg = dp.rawWeightKg;
      if (maxKg == null || dp.rawWeightKg > maxKg) maxKg = dp.rawWeightKg;
    }

    final overallChangeKg = chartPoints.length >= 2
        ? chartPoints.last.rawWeightKg - chartPoints.first.rawWeightKg
        : null;

    // Goal progress computed from full persisted history
    final startingKg = sortedAsc.first.weightKg;
    final currentKg = sortedAsc.last.weightKg;
    final totalChangeKg = sortedAsc.length >= 2 ? currentKg - startingKg : null;

    final elapsedDays =
        sortedAsc.last.recordedAt.difference(sortedAsc.first.recordedAt).inHours /
        24.0;
    final weeklyRateKg =
        (sortedAsc.length >= 2 && elapsedDays >= 3.0 && totalChangeKg != null)
        ? (totalChangeKg / elapsedDays) * 7.0
        : null;

    bool isLossGoal = true;
    double? remainingKg;
    double? progressFraction;
    bool hasSufficientData = sortedAsc.length >= 2;
    bool isMovingTowardGoal = false;

    if (goalWeightKg != null) {
      isLossGoal = goalWeightKg <= startingKg;
      remainingKg = (currentKg - goalWeightKg).abs();

      final totalTargetDelta = startingKg - goalWeightKg;
      if (hasSufficientData && totalTargetDelta.abs() >= 0.05) {
        final achievedDelta = startingKg - currentKg;
        progressFraction = (achievedDelta / totalTargetDelta).clamp(0.0, 1.0);
        isMovingTowardGoal = remainingKg < 0.05 || achievedDelta * totalTargetDelta > 0;
      } else if (remainingKg < 0.05) {
        progressFraction = 1.0;
        isMovingTowardGoal = true;
      }
    }

    return BodyWeightAnalytics(
      entriesDesc: sortedDesc,
      chartPoints: chartPoints,
      minWeightKg: minKg,
      maxWeightKg: maxKg,
      overallChangeKg: overallChangeKg,
      goalProgress: GoalWeightProgress(
        startingWeightKg: startingKg,
        currentWeightKg: currentKg,
        goalWeightKg: goalWeightKg,
        totalChangeKg: totalChangeKg,
        remainingKg: remainingKg,
        weeklyRateKg: weeklyRateKg,
        progressFraction: progressFraction,
        isLossGoal: isLossGoal,
        hasSufficientData: hasSufficientData,
        isMovingTowardGoal: isMovingTowardGoal,
      ),
      weightUnit: weightUnit,
      range: range,
    );
  }

  static BodyMeasurementAnalytics computeBodyMeasurementAnalytics({
    required List<BodyMeasurementEntry> entries,
    required String selectedPart,
    required String measurementUnit,
    WeightTimeRange range = WeightTimeRange.month,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final byPart = <String, List<BodyMeasurementEntry>>{};
    for (final part in kBodyMeasurementParts) {
      byPart[part] = [];
    }
    for (final e in entries) {
      byPart.putIfAbsent(e.partName, () => []).add(e);
    }

    final summaries = <String, BodyMeasurementSummary>{};
    for (final entry in byPart.entries) {
      final list = List<BodyMeasurementEntry>.from(entry.value)
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      summaries[entry.key] = BodyMeasurementSummary(
        partName: entry.key,
        latestCm: list.isNotEmpty ? list.first.valueCm : null,
        previousCm: list.length > 1 ? list[1].valueCm : null,
        latestRecordedAt: list.isNotEmpty ? list.first.recordedAt : null,
      );
    }

    final partEntriesDesc = List<BodyMeasurementEntry>.from(
      byPart[selectedPart] ?? const [],
    )..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    final partEntriesAsc = partEntriesDesc.reversed.toList(growable: false);

    final cutoff = switch (range) {
      WeightTimeRange.week => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 6)),
      WeightTimeRange.month => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 29)),
      WeightTimeRange.threeMonths => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 89)),
      WeightTimeRange.sixMonths => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 179)),
      WeightTimeRange.year => _dayOnly(
        referenceNow,
      ).subtract(const Duration(days: 364)),
      WeightTimeRange.all => null,
    };

    final chartPoints = <BodyMeasurementChartPoint>[];
    for (final e in partEntriesAsc) {
      final day = _dayOnly(e.recordedAt);
      if (cutoff != null && day.isBefore(cutoff)) continue;
      chartPoints.add(
        BodyMeasurementChartPoint(date: e.recordedAt, valueCm: e.valueCm),
      );
    }

    final changeInRangeCm = chartPoints.length >= 2
        ? chartPoints.last.valueCm - chartPoints.first.valueCm
        : null;

    return BodyMeasurementAnalytics(
      selectedPart: selectedPart,
      summariesByPart: summaries,
      entriesDescForPart: partEntriesDesc,
      chartPointsForPart: chartPoints,
      changeInRangeCm: changeInRangeCm,
      measurementUnit: measurementUnit,
      range: range,
    );
  }

  static const Map<String, String> _muscleLabels = {
    'chest': 'Chest',
    'shoulders': 'Shoulders',
    'biceps': 'Biceps',
    'forearm': 'Forearms',
    'abs': 'Abs',
    'quads': 'Quads',
    'trapezius': 'Trapezius',
    'upper_back': 'Upper Back',
    'lats': 'Lats',
    'lower_back': 'Lower Back',
    'triceps': 'Triceps',
    'glutes': 'Glutes',
    'harmstrings': 'Hamstrings',
    'calves': 'Calves',
  };

  /// Computes completed working sets per muscle group (Primary = 1.0 set,
  /// Secondary = 0.5 set, deduplicated per set so a muscle is never counted twice
  /// for the same set). Warm-up sets must be excluded by the caller.
  static MuscleDistributionAnalytics computeMuscleDistribution({
    required List<
      ({
        DateTime performedAt,
        int workingSetCount,
        Iterable<String> primaryMuscles,
        Iterable<String> secondaryMuscles,
      })
    >
    exerciseRecords,
    required MuscleDistributionPeriod period,
    int weekStartDay = 1,
    int weeklyMinTarget = 10,
    int weeklyMaxTarget = 20,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final today = _dayOnly(referenceNow);

    final DateTime startBound;
    if (period == MuscleDistributionPeriod.thisWeek) {
      final delta = (today.weekday - weekStartDay + 7) % 7;
      startBound = today.subtract(Duration(days: delta));
    } else {
      startBound = DateTime(today.year, today.month, 1);
    }

    final totalSets = <String, double>{};
    final primaryCounts = <String, int>{};
    final secondaryCounts = <String, int>{};

    for (final rec in exerciseRecords) {
      final d = _dayOnly(rec.performedAt);
      if (d.isBefore(startBound) || rec.workingSetCount <= 0) continue;

      final primaryKeys = HomeAnalyticsCalculator.mapMuscleNamesToCanonicalKeys(
        rec.primaryMuscles,
      );
      final secondaryKeys =
          HomeAnalyticsCalculator.mapMuscleNamesToCanonicalKeys(
            rec.secondaryMuscles,
          ).difference(primaryKeys); // Deduplicate: primary wins on the same set

      for (final key in primaryKeys) {
        totalSets[key] = (totalSets[key] ?? 0.0) + rec.workingSetCount;
        primaryCounts[key] = (primaryCounts[key] ?? 0) + rec.workingSetCount;
      }
      for (final key in secondaryKeys) {
        totalSets[key] = (totalSets[key] ?? 0.0) + (rec.workingSetCount * 0.5);
        secondaryCounts[key] =
            (secondaryCounts[key] ?? 0) + rec.workingSetCount;
      }
    }

    final items = totalSets.entries
        .map(
          (e) => MuscleGroupVolumeItem(
            muscleKey: e.key,
            displayName: _muscleLabels[e.key] ?? e.key,
            workingSets: e.value,
            primarySetCount: primaryCounts[e.key] ?? 0,
            secondarySetCount: secondaryCounts[e.key] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.workingSets.compareTo(a.workingSets));

    return MuscleDistributionAnalytics(
      period: period,
      items: items,
      weeklyMinTarget: weeklyMinTarget,
      weeklyMaxTarget: weeklyMaxTarget,
    );
  }

  /// Epley estimated 1RM for working sets with 1–15 reps.
  static double estimate1RmEpley(double weightKg, int reps) {
    if (weightKg <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return weightKg;
    final clampedReps = reps.clamp(1, 15);
    return weightKg * (1.0 + clampedReps / 30.0);
  }

  /// Computes per-exercise PRs and chronological session history from completed
  /// non-warmup working sets.
  static PersonalRecordsOverview computePersonalRecords({
    required List<
      ({
        int sessionId,
        DateTime startTime,
        int exerciseId,
        String exerciseName,
        bool isRepsOnly,
        double weightKg,
        int reps,
      })
    >
    completedWorkingSets,
    required String weightUnit,
  }) {
    if (completedWorkingSets.isEmpty) {
      return PersonalRecordsOverview(records: const [], weightUnit: weightUnit);
    }

    final setsByExercise =
        <
          int,
          List<
            ({
              int sessionId,
              DateTime startTime,
              int exerciseId,
              String exerciseName,
              bool isRepsOnly,
              double weightKg,
              int reps,
            })
          >
        >{};

    for (final s in completedWorkingSets) {
      setsByExercise.putIfAbsent(s.exerciseId, () => []).add(s);
    }

    final summaries = <ExercisePrSummary>[];
    for (final entry in setsByExercise.entries) {
      final exSets = List.of(entry.value)
        ..sort((a, b) => a.startTime.compareTo(b.startTime));
      final first = exSets.first;
      final isRepsOnly = first.isRepsOnly;

      double heaviest = 0.0;
      int bestRepsAtHeaviest = 0;
      double bestEst1Rm = 0.0;
      int maxReps = 0;
      DateTime? bestDate;

      // Group by sessionId to build chronological session points
      final bySession = <int, List<({DateTime dt, double w, int r})>>{};
      final orderedSessionIds = <int>[];
      for (final s in exSets) {
        if (!bySession.containsKey(s.sessionId)) {
          bySession[s.sessionId] = [];
          orderedSessionIds.add(s.sessionId);
        }
        bySession[s.sessionId]!.add((
          dt: s.startTime,
          w: s.weightKg,
          r: s.reps,
        ));
      }

      final historyPoints = <ExerciseSessionPoint>[];
      for (final sid in orderedSessionIds) {
        final sList = bySession[sid]!;
        final dt = sList.first.dt;
        double sessMaxW = 0.0;
        double sessBest1Rm = 0.0;
        int sessMaxR = 0;
        double sessBestW = 0.0;
        int sessBestR = 0;

        for (final st in sList) {
          if (!isRepsOnly && st.w > 0) {
            final est = estimate1RmEpley(st.w, st.r);
            if (est > sessBest1Rm) sessBest1Rm = est;
            if (st.w > sessMaxW || (st.w == sessMaxW && st.r > sessBestR)) {
              sessMaxW = st.w;
              sessBestW = st.w;
              sessBestR = st.r;
            }
            if (st.w > heaviest ||
                (st.w == heaviest && st.r > bestRepsAtHeaviest)) {
              heaviest = st.w;
              bestRepsAtHeaviest = st.r;
              bestDate = dt;
            }
            if (est > bestEst1Rm) bestEst1Rm = est;
          }
          if (st.r > sessMaxR) sessMaxR = st.r;
          if (st.r > maxReps) {
            maxReps = st.r;
            if (isRepsOnly) bestDate = dt;
          }
          if (isRepsOnly && st.r > sessBestR) {
            sessBestR = st.r;
          }
        }

        historyPoints.add(
          ExerciseSessionPoint(
            date: dt,
            maxWeightKg: sessMaxW,
            est1RmKg: sessBest1Rm,
            maxReps: sessMaxR,
            bestSetWeightKg: sessBestW,
            bestSetReps: sessBestR,
          ),
        );
      }

      final latest = exSets.last;
      summaries.add(
        ExercisePrSummary(
          exerciseId: entry.key,
          exerciseName: first.exerciseName,
          isRepsOnly: isRepsOnly,
          heaviestWeightKg: heaviest,
          est1RmKg: bestEst1Rm,
          maxReps: maxReps,
          bestSetRepsAtHeaviest: bestRepsAtHeaviest,
          latestWeightKg: latest.weightKg,
          latestReps: latest.reps,
          latestDate: latest.startTime,
          bestDate: bestDate,
          historyPointsAsc: historyPoints,
        ),
      );
    }

    summaries.sort((a, b) => a.exerciseName.compareTo(b.exerciseName));
    return PersonalRecordsOverview(records: summaries, weightUnit: weightUnit);
  }
}
