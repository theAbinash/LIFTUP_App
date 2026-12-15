enum WeightTimeRange { week, month, threeMonths, sixMonths, year, all }

class BodyWeightEntry {
  final int id;
  final String? syncId;
  final double weightKg;
  final DateTime recordedAt;
  final String? notes;

  const BodyWeightEntry({
    required this.id,
    this.syncId,
    required this.weightKg,
    required this.recordedAt,
    this.notes,
  });
}

class BodyWeightChartPoint {
  final DateTime date;
  final double rawWeightKg;
  final double movingAvg7dKg;

  const BodyWeightChartPoint({
    required this.date,
    required this.rawWeightKg,
    required this.movingAvg7dKg,
  });
}

class GoalWeightProgress {
  final double? startingWeightKg;
  final double? currentWeightKg;
  final double? goalWeightKg;
  final double? totalChangeKg;
  final double? remainingKg;
  final double? weeklyRateKg;
  final double? progressFraction;
  final bool isLossGoal;
  final bool hasSufficientData;
  final bool isMovingTowardGoal;

  const GoalWeightProgress({
    this.startingWeightKg,
    this.currentWeightKg,
    this.goalWeightKg,
    this.totalChangeKg,
    this.remainingKg,
    this.weeklyRateKg,
    this.progressFraction,
    this.isLossGoal = true,
    this.hasSufficientData = false,
    this.isMovingTowardGoal = false,
  });

  bool get hasGoal => goalWeightKg != null;
  bool get isGoalReached =>
      remainingKg != null && remainingKg! < 0.05 && hasGoal;
}

class BodyWeightAnalytics {
  final List<BodyWeightEntry> entriesDesc;
  final List<BodyWeightChartPoint> chartPoints;
  final double? minWeightKg;
  final double? maxWeightKg;
  final double? overallChangeKg;
  final GoalWeightProgress goalProgress;
  final String weightUnit;
  final WeightTimeRange range;

  const BodyWeightAnalytics({
    this.entriesDesc = const [],
    this.chartPoints = const [],
    this.minWeightKg,
    this.maxWeightKg,
    this.overallChangeKg,
    this.goalProgress = const GoalWeightProgress(),
    this.weightUnit = 'kg',
    this.range = WeightTimeRange.month,
  });
}
