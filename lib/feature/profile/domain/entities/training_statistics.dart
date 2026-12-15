class CalendarDayActivity {
  final DateTime date;
  final int workoutCount;
  final int workingSets;

  const CalendarDayActivity({
    required this.date,
    required this.workoutCount,
    required this.workingSets,
  });

  /// 0 = rest, 1 = light (1-5), 2 = moderate (6-12), 3 = high (13-20), 4 = peak (21+)
  int get intensityLevel {
    if (workoutCount <= 0) return 0;
    if (workingSets <= 5) return 1;
    if (workingSets <= 12) return 2;
    if (workingSets <= 20) return 3;
    return 4;
  }
}

class CalendarSessionSummary {
  final int sessionId;
  final String routineName;
  final DateTime startTime;
  final int durationMs;
  final int workingSets;
  final double volumeKg;

  const CalendarSessionSummary({
    required this.sessionId,
    required this.routineName,
    required this.startTime,
    required this.durationMs,
    required this.workingSets,
    required this.volumeKg,
  });
}

class MostPerformedExercise {
  final int exerciseId;
  final String exerciseName;
  final int sessionCount;
  final int totalCompletedSets;
  final double latestWeightKg;
  final int latestReps;
  final DateTime? latestDate;

  const MostPerformedExercise({
    required this.exerciseId,
    required this.exerciseName,
    required this.sessionCount,
    required this.totalCompletedSets,
    required this.latestWeightKg,
    required this.latestReps,
    this.latestDate,
  });
}

class AllTimeTrainingTotals {
  final int totalWorkouts;
  final int totalDurationMs;
  final int totalCompletedSets;
  final int totalReps;
  final double totalVolumeKg;
  final int totalExercisesPerformed;
  final int trainingDays;
  final int weeklyStreak;
  final int weeklyGoal;
  final String weightUnit;

  const AllTimeTrainingTotals({
    this.totalWorkouts = 0,
    this.totalDurationMs = 0,
    this.totalCompletedSets = 0,
    this.totalReps = 0,
    this.totalVolumeKg = 0.0,
    this.totalExercisesPerformed = 0,
    this.trainingDays = 0,
    this.weeklyStreak = 0,
    this.weeklyGoal = 4,
    this.weightUnit = 'kg',
  });

  double get totalHours => totalDurationMs / 3600000.0;
}

class TrainingStatistics {
  final int selectedYear;
  final List<int> availableYears;
  final AllTimeTrainingTotals totals;
  final Map<DateTime, CalendarDayActivity> dayActivities;
  final Map<DateTime, List<CalendarSessionSummary>> sessionsByDate;
  final List<MostPerformedExercise> mostPerformedExercises;

  const TrainingStatistics({
    required this.selectedYear,
    this.availableYears = const [],
    this.totals = const AllTimeTrainingTotals(),
    this.dayActivities = const {},
    this.sessionsByDate = const {},
    this.mostPerformedExercises = const [],
  });
}
