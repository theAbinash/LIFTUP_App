import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';

class WorkoutPersonalRecord {
  final int exerciseId;
  final String exerciseName;
  final String recordType; // 'Weight', 'Est. 1RM', 'Reps', 'Duration', 'Distance'
  final double newValue;
  final double? previousBest;
  final String unit;

  const WorkoutPersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.recordType,
    required this.newValue,
    this.previousBest,
    required this.unit,
  });
}

class RoutineTargetDiffItem {
  final int exerciseId;
  final String exerciseName;
  final int setIndex;
  final double? oldWeight;
  final double? newWeight;
  final int? oldReps;
  final int? newReps;

  const RoutineTargetDiffItem({
    required this.exerciseId,
    required this.exerciseName,
    required this.setIndex,
    this.oldWeight,
    this.newWeight,
    this.oldReps,
    this.newReps,
  });
}

class WorkoutSummaryStats {
  final Duration duration;
  final int totalCompletedSets;
  final int totalWorkingSets;
  final double totalVolumeKg;
  final int totalReps;
  final int exercisesCompleted;
  final Map<String, double> musclesWorked; // muscle -> weighted score

  const WorkoutSummaryStats({
    required this.duration,
    required this.totalCompletedSets,
    required this.totalWorkingSets,
    required this.totalVolumeKg,
    required this.totalReps,
    required this.exercisesCompleted,
    required this.musclesWorked,
  });
}

class WorkoutSummaryCalculator {
  /// Computes summary statistics from [session].
  /// Warm-up sets (`setType == 'warmup'`) are included in [totalCompletedSets]
  /// but excluded from [totalWorkingSets], [totalVolumeKg], and [totalReps].
  static WorkoutSummaryStats computeStats(
    WorkoutSessionEntity session, {
    Map<int, ({List<String> primary, List<String> secondary})> musclesMap =
        const {},
  }) {
    int completedSets = 0;
    int workingSets = 0;
    double volumeKg = 0;
    int totalReps = 0;
    int exercisesCompleted = 0;
    final muscleScores = <String, double>{};

    for (final ex in session.exerciseList) {
      if (ex.isSkipped) continue;

      final completedInEx = ex.setValueList.where((s) => s.isCompleted).toList();
      if (completedInEx.isEmpty) continue;
      exercisesCompleted++;

      int workingInEx = 0;
      for (final s in completedInEx) {
        completedSets++;
        if (s.setType == 'warmup') continue;

        workingSets++;
        workingInEx++;

        final reps = s.setRepsCount ?? 0;
        final weight = s.setWeight ?? 0;
        if (reps > 0) {
          totalReps += reps;
        }
        // Weight-based volume only when both weight and reps are positive
        if (weight > 0 && reps > 0) {
          volumeKg += weight * reps;
        }
      }

      if (workingInEx > 0) {
        final mapping = musclesMap[ex.exerciseId];
        final primaryList = (mapping != null && mapping.primary.isNotEmpty)
            ? mapping.primary
            : ex.exerciseBodyParts;
        final secondaryList = mapping?.secondary ?? const <String>[];

        // Deduplicate muscles within the same exercise (primary takes precedence)
        final seenForExercise = <String>{};
        for (final m in primaryList) {
          final clean = m.trim();
          if (clean.isEmpty || !seenForExercise.add(clean.toLowerCase())) {
            continue;
          }
          muscleScores[clean] = (muscleScores[clean] ?? 0) + workingInEx;
        }
        for (final m in secondaryList) {
          final clean = m.trim();
          if (clean.isEmpty || !seenForExercise.add(clean.toLowerCase())) {
            continue;
          }
          muscleScores[clean] =
              (muscleScores[clean] ?? 0) + (workingInEx * 0.5);
        }
      }
    }

    final duration = Duration(
      milliseconds: session.durationMs ?? session.elapsedMilliseconds ?? 0,
    );

    return WorkoutSummaryStats(
      duration: duration,
      totalCompletedSets: completedSets,
      totalWorkingSets: workingSets,
      totalVolumeKg: volumeKg,
      totalReps: totalReps,
      exercisesCompleted: exercisesCompleted,
      musclesWorked: muscleScores,
    );
  }

  /// Estimates 1RM using Epley formula for working sets.
  static double estimate1RM(double weightKg, int reps) {
    if (weightKg <= 0 || reps <= 0) return 0;
    if (reps == 1) return weightKg;
    return weightKg * (1.0 + (reps / 30.0));
  }

  /// Extracts non-warmup completed sets from [exercise].
  static List<dynamic> workingCompletedSets(RoutineExerciseEntity exercise) {
    return exercise.setValueList
        .where((s) => s.isCompleted && s.setType != 'warmup')
        .toList();
  }
}
