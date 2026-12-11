class WorkoutSetEntity {
  final int? workoutSetId;
  final String? syncId;
  final int? setId;
  final int setIndex;
  final double? actualWeight;
  final int? actualReps;
  final int? actualDistance;
  final int? actualDuration;
  final String setType;
  final double? rpe;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const WorkoutSetEntity({
    this.workoutSetId,
    this.syncId,
    this.setId,
    this.setIndex = 1,
    this.actualWeight,
    this.actualReps,
    this.actualDistance,
    this.actualDuration,
    this.setType = 'normal',
    this.rpe,
    this.isCompleted = false,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });
}
