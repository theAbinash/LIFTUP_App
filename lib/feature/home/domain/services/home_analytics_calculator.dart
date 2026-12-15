import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';

enum WeekDayStatus { trained, rest, missed }

class WeekDayActivity {
  final DateTime date;
  final String label;
  final bool isToday;
  final WeekDayStatus status;

  const WeekDayActivity({
    required this.date,
    required this.label,
    required this.isToday,
    required this.status,
  });
}

class WeeklyStatsSummary {
  final int weeklyGoal;
  final int weekStartDay; // 1 = Mon .. 7 = Sun
  final int completedThisWeek;
  final int weekStreak;
  final Duration totalDurationThisWeek;
  final double totalVolumeKgThisWeek;
  final List<WeekDayActivity> days;

  const WeeklyStatsSummary({
    this.weeklyGoal = 4,
    this.weekStartDay = 1,
    this.completedThisWeek = 0,
    this.weekStreak = 0,
    this.totalDurationThisWeek = Duration.zero,
    this.totalVolumeKgThisWeek = 0.0,
    this.days = const [],
  });
}

class HomeAnalyticsCalculator {
  static const List<String> _weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// Normalizes [dt] to local calendar date (00:00:00).
  static DateTime normalizeDate(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  /// Returns the start of the week containing [date], using [weekStartDay] (1=Mon..7=Sun).
  /// Handles month and year boundaries cleanly via calendar day arithmetic.
  static DateTime startOfWeek(DateTime date, {int weekStartDay = 1}) {
    final normalized = normalizeDate(date);
    final diff = (normalized.weekday - weekStartDay + 7) % 7;
    return DateTime(normalized.year, normalized.month, normalized.day - diff);
  }

  /// Computes weekly goal progress, consecutive successful-week streak,
  /// 7-day activity strip, and weekly duration/volume summary.
  static WeeklyStatsSummary computeWeeklyStats({
    required List<({DateTime startTime, int durationMs, double volumeKg})>
    completedSessions,
    required int weeklyGoal,
    int weekStartDay = 1,
    DateTime? now,
    Set<int> plannedWeekdays = const {},
  }) {
    final safeGoal = weeklyGoal.clamp(1, 7);
    final safeStartDay = weekStartDay.clamp(1, 7);
    final today = normalizeDate(now ?? DateTime.now());
    final currentWeekStart = startOfWeek(today, weekStartDay: safeStartDay);
    final nextWeekStart = DateTime(
      currentWeekStart.year,
      currentWeekStart.month,
      currentWeekStart.day + 7,
    );

    // Group completed session counts by week start date
    final countsByWeek = <DateTime, int>{};
    final trainedDatesThisWeek = <DateTime>{};
    int durationMsThisWeek = 0;
    double volumeKgThisWeek = 0.0;

    for (final s in completedSessions) {
      final d = normalizeDate(s.startTime);
      final wStart = startOfWeek(d, weekStartDay: safeStartDay);
      countsByWeek[wStart] = (countsByWeek[wStart] ?? 0) + 1;

      if (!d.isBefore(currentWeekStart) && d.isBefore(nextWeekStart)) {
        trainedDatesThisWeek.add(d);
        durationMsThisWeek += s.durationMs > 0 ? s.durationMs : 0;
        volumeKgThisWeek += s.volumeKg > 0 ? s.volumeKg : 0.0;
      }
    }

    final completedThisWeek = countsByWeek[currentWeekStart] ?? 0;

    // Weekly streak: consecutive weeks meeting weeklyGoal.
    // Incomplete current week does NOT break the streak.
    int streak = 0;
    if (completedThisWeek >= safeGoal) {
      streak++;
    }
    var cursorWeek = DateTime(
      currentWeekStart.year,
      currentWeekStart.month,
      currentWeekStart.day - 7,
    );
    while ((countsByWeek[cursorWeek] ?? 0) >= safeGoal) {
      streak++;
      cursorWeek = DateTime(
        cursorWeek.year,
        cursorWeek.month,
        cursorWeek.day - 7,
      );
    }

    // Build 7-day strip starting at currentWeekStart
    final days = <WeekDayActivity>[];
    for (int i = 0; i < 7; i++) {
      final dayDate = DateTime(
        currentWeekStart.year,
        currentWeekStart.month,
        currentWeekStart.day + i,
      );
      final isTrained = trainedDatesThisWeek.contains(dayDate);
      final isPast = dayDate.isBefore(today);
      final isPlanned = plannedWeekdays.contains(dayDate.weekday);

      final WeekDayStatus status;
      if (isTrained) {
        status = WeekDayStatus.trained;
      } else if (isPast && isPlanned) {
        status = WeekDayStatus.missed;
      } else {
        status = WeekDayStatus.rest;
      }

      days.add(
        WeekDayActivity(
          date: dayDate,
          label: _weekdayNames[dayDate.weekday - 1],
          isToday: dayDate == today,
          status: status,
        ),
      );
    }

    return WeeklyStatsSummary(
      weeklyGoal: safeGoal,
      weekStartDay: safeStartDay,
      completedThisWeek: completedThisWeek,
      weekStreak: streak,
      totalDurationThisWeek: Duration(milliseconds: durationMsThisWeek),
      totalVolumeKgThisWeek: volumeKgThisWeek,
      days: days,
    );
  }

  /// Computes per-session PR badges and the Home PR Highlight from completed
  /// non-warmup working sets ordered chronologically.
  static ({
    Map<int, String> prExerciseBySessionId,
    HomePrHighlight? prHighlight,
  }) computePrHighlights({
    required List<
      ({
        int sessionId,
        DateTime startTime,
        int exerciseId,
        String exerciseName,
        String trackingType,
        double weightKg,
        int reps,
      })
    >
    completedWorkingSets,
    int? latestSessionId,
  }) {
    if (completedWorkingSets.isEmpty) {
      return (prExerciseBySessionId: const {}, prHighlight: null);
    }

    final setsBySession =
        <
          int,
          List<
            ({
              int sessionId,
              DateTime startTime,
              int exerciseId,
              String exerciseName,
              String trackingType,
              double weightKg,
              int reps,
            })
          >
        >{};
    final orderedSessionIds = <int>[];
    for (final s in completedWorkingSets) {
      if (!setsBySession.containsKey(s.sessionId)) {
        setsBySession[s.sessionId] = [];
        orderedSessionIds.add(s.sessionId);
      }
      setsBySession[s.sessionId]!.add(s);
    }

    final priorBestWeight = <int, double>{};
    final priorBestReps = <int, int>{};
    final prExerciseBySessionId = <int, String>{};
    HomePrHighlight? latestPr;
    HomePrHighlight? strongestFallback;

    for (final sessionId in orderedSessionIds) {
      final sessionSets = setsBySession[sessionId]!;

      // Track best performance per exercise within this session
      final sessionBestByEx =
          <
            int,
            ({
              String name,
              String trackingType,
              double weightKg,
              int reps,
              DateTime startTime,
            })
          >{};

      for (final s in sessionSets) {
        final existing = sessionBestByEx[s.exerciseId];
        if (existing == null) {
          sessionBestByEx[s.exerciseId] = (
            name: s.exerciseName,
            trackingType: s.trackingType,
            weightKg: s.weightKg,
            reps: s.reps,
            startTime: s.startTime,
          );
        } else {
          final isBetterWeight =
              s.weightKg > existing.weightKg ||
              (s.weightKg == existing.weightKg && s.reps > existing.reps);
          final isBetterRepsOnly =
              s.trackingType == 'reps_only' && s.reps > existing.reps;
          if (isBetterWeight || isBetterRepsOnly) {
            sessionBestByEx[s.exerciseId] = (
              name: s.exerciseName,
              trackingType: s.trackingType,
              weightKg: s.weightKg,
              reps: s.reps,
              startTime: s.startTime,
            );
          }
        }
      }

      for (final entry in sessionBestByEx.entries) {
        final exId = entry.key;
        final best = entry.value;
        final hasPrior =
            priorBestWeight.containsKey(exId) ||
            priorBestReps.containsKey(exId);

        if (hasPrior) {
          if (best.weightKg > (priorBestWeight[exId] ?? 0.0) &&
              best.weightKg > 0) {
            prExerciseBySessionId.putIfAbsent(sessionId, () => best.name);
            latestPr = HomePrHighlight(
              workoutSessionId: sessionId,
              exerciseId: exId,
              exerciseName: best.name,
              recordType: 'Weight',
              weightKg: best.weightKg,
              reps: best.reps,
              achievedAt: best.startTime,
              isNewFromLatestSession: sessionId == latestSessionId,
            );
          } else if (best.trackingType == 'reps_only' &&
              best.reps > (priorBestReps[exId] ?? 0) &&
              best.reps > 0) {
            prExerciseBySessionId.putIfAbsent(sessionId, () => best.name);
            latestPr = HomePrHighlight(
              workoutSessionId: sessionId,
              exerciseId: exId,
              exerciseName: best.name,
              recordType: 'Reps',
              weightKg: best.weightKg,
              reps: best.reps,
              achievedAt: best.startTime,
              isNewFromLatestSession: sessionId == latestSessionId,
            );
          }
        }

        if (best.weightKg > (priorBestWeight[exId] ?? 0.0)) {
          priorBestWeight[exId] = best.weightKg;
        }
        if (best.reps > (priorBestReps[exId] ?? 0)) {
          priorBestReps[exId] = best.reps;
        }

        if (best.weightKg > 0 || best.reps > 0) {
          if (strongestFallback == null ||
              best.weightKg > strongestFallback.weightKg ||
              (best.weightKg == strongestFallback.weightKg &&
                  best.reps > strongestFallback.reps)) {
            strongestFallback = HomePrHighlight(
              workoutSessionId: sessionId,
              exerciseId: exId,
              exerciseName: best.name,
              recordType: best.weightKg > 0 ? 'Weight' : 'Reps',
              weightKg: best.weightKg,
              reps: best.reps,
              achievedAt: best.startTime,
              isNewFromLatestSession: false,
            );
          }
        }
      }
    }

    return (
      prExerciseBySessionId: prExerciseBySessionId,
      prHighlight: latestPr ?? strongestFallback,
    );
  }

  static const List<({String key, String label, bool isFront})> _canonicalMuscles = [
    // Front
    (key: 'chest', label: 'Chest', isFront: true),
    (key: 'shoulders', label: 'Shoulders', isFront: true),
    (key: 'biceps', label: 'Biceps', isFront: true),
    (key: 'forearm', label: 'Forearms', isFront: true),
    (key: 'abs', label: 'Abs', isFront: true),
    (key: 'quads', label: 'Quadriceps', isFront: true),
    // Back
    (key: 'trapezius', label: 'Trapezius', isFront: false),
    (key: 'upper_back', label: 'Upper Back', isFront: false),
    (key: 'lats', label: 'Lats', isFront: false),
    (key: 'triceps', label: 'Triceps', isFront: false),
    (key: 'lower_back', label: 'Lower Back', isFront: false),
    (key: 'glutes', label: 'Glutes', isFront: false),
    (key: 'harmstrings', label: 'Hamstrings', isFront: false),
    (key: 'calves', label: 'Calves', isFront: false),
  ];

  static Set<String> mapMuscleNamesToCanonicalKeys(Iterable<String> rawNames) {
    final keys = <String>{};
    for (final raw in rawNames) {
      final normalized = raw.trim().toLowerCase();
      if (normalized.isEmpty) continue;
      if (normalized.contains('chest') || normalized.contains('pec')) {
        keys.add('chest');
      } else if (normalized.contains('shoulder') ||
          normalized.contains('delt')) {
        keys.add('shoulders');
      } else if (normalized.contains('bicep')) {
        keys.add('biceps');
      } else if (normalized.contains('forearm')) {
        keys.add('forearm');
      } else if (normalized.contains('ab') ||
          normalized.contains('core') ||
          normalized.contains('oblique')) {
        keys.add('abs');
      } else if (normalized.contains('quad')) {
        keys.add('quads');
      } else if (normalized.contains('trap')) {
        keys.add('trapezius');
      } else if (normalized.contains('upper back') ||
          normalized.contains('upper_back') ||
          normalized.contains('middle back') ||
          normalized.contains('rhomboid')) {
        keys.add('upper_back');
      } else if (normalized.contains('lat')) {
        keys.add('lats');
      } else if (normalized.contains('lower back') ||
          normalized.contains('lower_back')) {
        keys.add('lower_back');
      } else if (normalized == 'back') {
        keys.addAll(['lats', 'upper_back', 'lower_back', 'trapezius']);
      } else if (normalized.contains('tricep')) {
        keys.add('triceps');
      } else if (normalized.contains('glute')) {
        keys.add('glutes');
      } else if (normalized.contains('hamstring') ||
          normalized.contains('harmstring')) {
        keys.add('harmstrings');
      } else if (normalized.contains('calv') || normalized.contains('calf')) {
        keys.add('calves');
      } else if (normalized == 'legs') {
        keys.addAll(['quads', 'harmstrings', 'calves', 'glutes']);
      }
    }
    return keys;
  }

  /// Computes training-recency state (<24h, <48h, Fresh) for each canonical
  /// muscle group from completed working-set records.
  static List<MuscleRecoveryItem> computeMuscleRecovery({
    required List<({DateTime trainedAt, Iterable<String> muscleNames})>
    muscleTrainEvents,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final latestByMuscle = <String, DateTime>{};

    for (final event in muscleTrainEvents) {
      final keys = mapMuscleNamesToCanonicalKeys(event.muscleNames);
      for (final key in keys) {
        final existing = latestByMuscle[key];
        if (existing == null || event.trainedAt.isAfter(existing)) {
          latestByMuscle[key] = event.trainedAt;
        }
      }
    }

    return _canonicalMuscles
        .map((m) {
          final last = latestByMuscle[m.key];
          final MuscleRecencyState state;
          if (last == null) {
            state = MuscleRecencyState.fresh;
          } else {
            final elapsed = referenceNow.difference(last);
            if (elapsed.inHours < 24) {
              state = MuscleRecencyState.within24h;
            } else if (elapsed.inHours < 48) {
              state = MuscleRecencyState.within48h;
            } else {
              state = MuscleRecencyState.fresh;
            }
          }
          return MuscleRecoveryItem(
            muscleKey: m.key,
            displayName: m.label,
            isFront: m.isFront,
            state: state,
            lastTrainedAt: last,
          );
        })
        .toList(growable: false);
  }

  /// Determines whether to show the Comeback Prompt (7+ days inactive) or a
  /// welcoming first-workout prompt, respecting recent dismissals.
  static ComebackPromptData computeComebackPrompt({
    required DateTime? lastCompletedWorkoutAt,
    required bool hasActiveSession,
    required DateTime? dismissedAt,
    RoutineEntity? suggestedRoutine,
    DateTime? now,
  }) {
    if (hasActiveSession) {
      return const ComebackPromptData(type: ComebackPromptType.none);
    }

    final referenceNow = now ?? DateTime.now();

    if (lastCompletedWorkoutAt == null) {
      if (dismissedAt != null) {
        return const ComebackPromptData(type: ComebackPromptType.none);
      }
      return ComebackPromptData(
        type: ComebackPromptType.firstWorkout,
        daysSinceLastWorkout: 0,
        suggestedRoutine: suggestedRoutine,
      );
    }

    final daysInactive = referenceNow.difference(lastCompletedWorkoutAt).inDays;
    if (daysInactive < 7) {
      return const ComebackPromptData(type: ComebackPromptType.none);
    }

    // Avoid showing repeatedly after every launch once dismissed within 7 days.
    if (dismissedAt != null &&
        referenceNow.difference(dismissedAt).inDays < 7) {
      return const ComebackPromptData(type: ComebackPromptType.none);
    }

    return ComebackPromptData(
      type: ComebackPromptType.inactiveReturn,
      daysSinceLastWorkout: daysInactive,
      suggestedRoutine: suggestedRoutine,
    );
  }
}
