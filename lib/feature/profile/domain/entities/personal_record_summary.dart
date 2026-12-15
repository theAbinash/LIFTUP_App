enum ExerciseProgressMetric { maxWeight, estOneRepMax, maxReps }

class ExerciseSessionPoint {
  final DateTime date;
  final double maxWeightKg;
  final double est1RmKg;
  final int maxReps;
  final double bestSetWeightKg;
  final int bestSetReps;

  const ExerciseSessionPoint({
    required this.date,
    required this.maxWeightKg,
    required this.est1RmKg,
    required this.maxReps,
    required this.bestSetWeightKg,
    required this.bestSetReps,
  });
}

class ExercisePrSummary {
  final int exerciseId;
  final String exerciseName;
  final bool isRepsOnly;
  final double heaviestWeightKg;
  final double est1RmKg;
  final int maxReps;
  final int bestSetRepsAtHeaviest;
  final double latestWeightKg;
  final int latestReps;
  final DateTime? latestDate;
  final DateTime? bestDate;
  final List<ExerciseSessionPoint> historyPointsAsc;

  const ExercisePrSummary({
    required this.exerciseId,
    required this.exerciseName,
    required this.isRepsOnly,
    required this.heaviestWeightKg,
    required this.est1RmKg,
    required this.maxReps,
    required this.bestSetRepsAtHeaviest,
    required this.latestWeightKg,
    required this.latestReps,
    this.latestDate,
    this.bestDate,
    this.historyPointsAsc = const [],
  });
}

class PersonalRecordsOverview {
  final List<ExercisePrSummary> records;
  final String weightUnit;

  const PersonalRecordsOverview({
    this.records = const [],
    this.weightUnit = 'kg',
  });
}
