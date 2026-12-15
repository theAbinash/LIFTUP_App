class RoutineSetEntity {
  int? setId;
  int? workoutSetId;
  int? setRoutineDetailId;
  int setCount;
  double? setWeight;
  double? prevSetWeight;
  int? setRepsCount;
  int? prevRepsCount;
  int? setDistance;
  int? prevSetDistance;
  int? setDuration;
  int? prevSetDuration;
  bool isCompleted;
  String setType;
  double? rpe;
  DateTime? completedAt;

  RoutineSetEntity({
    this.setId,
    this.workoutSetId,
    this.setRoutineDetailId,
    required this.setCount,
    this.setWeight,
    this.setRepsCount,
    this.setDistance,
    this.setDuration,
    this.prevRepsCount,
    this.prevSetDistance,
    this.prevSetDuration,
    this.prevSetWeight,
    this.isCompleted = false,
    this.setType = 'normal',
    this.rpe,
    this.completedAt,
  });
}
