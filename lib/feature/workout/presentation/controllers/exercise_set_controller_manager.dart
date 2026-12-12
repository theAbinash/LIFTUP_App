import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';

import 'exercise_set_controller.dart';

class ExerciseSetControllerManager {
  final Map<int, ExerciseSetController> _controllers = {};

  ExerciseSetController controllerFor(RoutineSetEntity set) {
    final key = identityHashCode(set);

    // Pre-fill from previous performance when no routine target is set
    if ((set.setWeight == null || set.setWeight == 0) &&
        set.prevSetWeight != null &&
        set.prevSetWeight! > 0) {
      set.setWeight = set.prevSetWeight;
    }
    if ((set.setRepsCount == null || set.setRepsCount == 0) &&
        set.prevRepsCount != null &&
        set.prevRepsCount! > 0) {
      set.setRepsCount = set.prevRepsCount;
    }
    if ((set.setDistance == null || set.setDistance == 0) &&
        set.prevSetDistance != null &&
        set.prevSetDistance! > 0) {
      set.setDistance = set.prevSetDistance;
    }
    if ((set.setDuration == null || set.setDuration == 0) &&
        set.prevSetDuration != null &&
        set.prevSetDuration! > 0) {
      set.setDuration = set.prevSetDuration;
    }

    return _controllers.putIfAbsent(
      key,
      () => ExerciseSetController(
        weight: _formatNum(set.setWeight),
        reps: set.setRepsCount?.toString() ?? '',
        distance: set.setDistance?.toString() ?? '',
        duration: set.setDuration?.toString() ?? '',
      ),
    );
  }

  String _formatNum(double? val) {
    if (val == null) return '';
    return val % 1 == 0 ? val.toInt().toString() : val.toString();
  }

  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
  }
}