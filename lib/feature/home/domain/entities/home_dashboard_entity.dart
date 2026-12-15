import 'package:liftup/feature/home/domain/services/home_analytics_calculator.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';

class TodayWorkoutPlan {
  final WorkoutSessionEntity? activeSession;
  final RoutineEntity? nextRoutine;
  final String? completedTodayRoutineName;
  final int estimatedMinutes;

  const TodayWorkoutPlan({
    this.activeSession,
    this.nextRoutine,
    this.completedTodayRoutineName,
    this.estimatedMinutes = 0,
  });

  bool get hasActiveSession => activeSession != null;
  bool get isCompletedToday =>
      activeSession == null && completedTodayRoutineName != null;
  bool get hasNextRoutine =>
      activeSession == null && !isCompletedToday && nextRoutine != null;
}

class BodyWeightSummary {
  final double? latestWeightKg;
  final double? previousWeightKg;
  final DateTime? latestRecordedAt;
  final String weightUnit;

  const BodyWeightSummary({
    this.latestWeightKg,
    this.previousWeightKg,
    this.latestRecordedAt,
    this.weightUnit = 'kg',
  });

  bool get hasWeight => latestWeightKg != null;

  double? get deltaKg => (latestWeightKg != null && previousWeightKg != null)
      ? latestWeightKg! - previousWeightKg!
      : null;
}

class RecentWorkoutItem {
  final int workoutSessionId;
  final String routineName;
  final DateTime startTime;
  final int durationMs;
  final int exerciseCount;
  final int completedSetCount;
  final double volumeKg;
  final String? prExerciseName;

  const RecentWorkoutItem({
    required this.workoutSessionId,
    required this.routineName,
    required this.startTime,
    required this.durationMs,
    required this.exerciseCount,
    required this.completedSetCount,
    required this.volumeKg,
    this.prExerciseName,
  });
}

class HomePrHighlight {
  final int workoutSessionId;
  final int exerciseId;
  final String exerciseName;
  final String recordType;
  final double weightKg;
  final int reps;
  final DateTime achievedAt;
  final bool isNewFromLatestSession;

  const HomePrHighlight({
    required this.workoutSessionId,
    required this.exerciseId,
    required this.exerciseName,
    required this.recordType,
    required this.weightKg,
    required this.reps,
    required this.achievedAt,
    required this.isNewFromLatestSession,
  });
}

enum MuscleRecencyState { within24h, within48h, fresh }

class MuscleRecoveryItem {
  final String muscleKey;
  final String displayName;
  final bool isFront;
  final MuscleRecencyState state;
  final DateTime? lastTrainedAt;

  const MuscleRecoveryItem({
    required this.muscleKey,
    required this.displayName,
    required this.isFront,
    required this.state,
    this.lastTrainedAt,
  });
}

enum ComebackPromptType { none, firstWorkout, inactiveReturn }

class ComebackPromptData {
  final ComebackPromptType type;
  final int daysSinceLastWorkout;
  final RoutineEntity? suggestedRoutine;

  const ComebackPromptData({
    this.type = ComebackPromptType.none,
    this.daysSinceLastWorkout = 0,
    this.suggestedRoutine,
  });

  bool get isVisible => type != ComebackPromptType.none;
}

class HomeDashboardEntity {
  final TodayWorkoutPlan todayWorkout;
  final WeeklyStatsSummary weeklyStats;
  final BodyWeightSummary bodyWeight;
  final HomePrHighlight? prHighlight;
  final List<RecentWorkoutItem> recentWorkouts;
  final List<MuscleRecoveryItem> muscleRecovery;
  final ComebackPromptData comebackPrompt;
  final List<RoutineEntity> routines;

  const HomeDashboardEntity({
    required this.todayWorkout,
    this.weeklyStats = const WeeklyStatsSummary(),
    this.bodyWeight = const BodyWeightSummary(),
    this.prHighlight,
    this.recentWorkouts = const [],
    this.muscleRecovery = const [],
    this.comebackPrompt = const ComebackPromptData(),
    this.routines = const [],
  });
}
