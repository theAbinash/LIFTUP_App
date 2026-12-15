enum MuscleDistributionPeriod { thisWeek, thisMonth }

enum VolumeGuidanceStatus { underTarget, withinRange, aboveRange }

class MuscleGroupVolumeItem {
  final String muscleKey;
  final String displayName;
  final double workingSets;
  final int primarySetCount;
  final int secondarySetCount;

  const MuscleGroupVolumeItem({
    required this.muscleKey,
    required this.displayName,
    required this.workingSets,
    required this.primarySetCount,
    required this.secondarySetCount,
  });

  VolumeGuidanceStatus statusForRange(int minTarget, int maxTarget) {
    if (workingSets < minTarget) return VolumeGuidanceStatus.underTarget;
    if (workingSets <= maxTarget) return VolumeGuidanceStatus.withinRange;
    return VolumeGuidanceStatus.aboveRange;
  }
}

class MuscleDistributionAnalytics {
  final MuscleDistributionPeriod period;
  final List<MuscleGroupVolumeItem> items;
  final int weeklyMinTarget;
  final int weeklyMaxTarget;

  const MuscleDistributionAnalytics({
    this.period = MuscleDistributionPeriod.thisWeek,
    this.items = const [],
    this.weeklyMinTarget = 10,
    this.weeklyMaxTarget = 20,
  });
}
