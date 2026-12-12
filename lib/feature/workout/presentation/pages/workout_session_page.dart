import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_confirm_dialog.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/domain/repositories/routine_repository.dart';
import 'package:liftup/feature/workout/presentation/controllers/exercise_set_controller_manager.dart';
import 'package:liftup/feature/workout/presentation/pages/exercise_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_save_page.dart';
import 'package:liftup/feature/workout/presentation/widgets/appbar/workout_app_bar.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_card.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/workout_exercise_body.dart';
import 'package:liftup/feature/workout/presentation/widgets/plate_calculator_sheet.dart';
import 'package:liftup/feature/workout/presentation/widgets/rest_timer_banner.dart';
import 'package:liftup/feature/workout/presentation/widgets/summary/workout_summary_card.dart';
import 'package:liftup/injection_container.dart' as di;
import 'package:shared_preferences/shared_preferences.dart';

class WorkoutSessionPage extends StatefulWidget {
  final WorkoutSessionEntity session;

  const WorkoutSessionPage({super.key, required this.session});

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage>
    with WidgetsBindingObserver {
  late WorkoutSessionEntity session;
  late final ExerciseSetControllerManager _controllerManager;
  late final RestTimerController _restTimerController;
  final Set<int> _expandedExercises = {};

  Timer? _timer;
  Duration _elapsed = Duration.zero;
  Duration _pausedAccumulated = Duration.zero;
  DateTime? _pausedAt;
  bool _isRunning = true;

  RoutineRepository get _routineRepo => di.sl<RoutineRepository>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    session = widget.session;
    _elapsed = DateTime.now().difference(session.startTime);
    if (_elapsed.isNegative) _elapsed = Duration.zero;
    _controllerManager = ExerciseSetControllerManager();
    _restTimerController = RestTimerController(
      prefs: di.sl.isRegistered<SharedPreferences>()
          ? di.sl<SharedPreferences>()
          : null,
    );
    _startTimer();
    _initAndLoadSession();
  }

  Future<void> _initAndLoadSession() async {
    try {
      final persisted = await _routineRepo.startOrResumeWorkoutSession(session);
      if (!mounted) return;
      setState(() {
        session = persisted;
      });
      await _loadPreviousPerformanceForExercises(session.exerciseList);
    } catch (_) {
      // Non-blocking: UI continues smoothly even if DB init is mocked/unavailable
    }
  }

  Future<void> _loadPreviousPerformanceForExercises(
    List<RoutineExerciseEntity> exercises,
  ) async {
    final ids = exercises
        .map((e) => e.exerciseId)
        .where((id) => id > 0)
        .toSet()
        .toList();
    if (ids.isEmpty) return;

    final prevMap = await _routineRepo.getLatestPreviousPerformance(ids);
    if (!mounted || prevMap.isEmpty) return;

    setState(() {
      for (final ex in exercises) {
        final prevForEx = prevMap[ex.exerciseId];
        if (prevForEx == null) continue;
        for (int i = 0; i < ex.setValueList.length; i++) {
          final set = ex.setValueList[i];
          final prev = prevForEx[set.setCount > 0 ? set.setCount : (i + 1)];
          if (prev != null) {
            set.prevSetWeight = prev.actualWeight;
            set.prevRepsCount = prev.actualReps;
            set.prevSetDuration = prev.actualDuration?.toInt();
            set.prevSetDistance = prev.actualDistance;
          }
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning) {
      _recalculateElapsed();
    }
  }

  void _recalculateElapsed() {
    final raw = DateTime.now().difference(session.startTime) - _pausedAccumulated;
    setState(() {
      _elapsed = raw.isNegative ? Duration.zero : raw;
      session.elapsedDuration = _elapsed;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _restTimerController.dispose();
    _controllerManager.dispose();
    super.dispose();
  }

  Future<void> _addSet(RoutineExerciseEntity exercise) async {
    final lastSet = exercise.setValueList.isNotEmpty
        ? exercise.setValueList.last
        : null;
    final newSet = RoutineSetEntity(
      setCount: exercise.setValueList.length + 1,
      setWeight: lastSet?.setWeight ?? 0,
      setRepsCount: lastSet?.setRepsCount ?? 0,
      setDistance: lastSet?.setDistance,
      setDuration: lastSet?.setDuration,
    );
    setState(() {
      exercise.setValueList.add(newSet);
    });
    if (exercise.workoutExerciseId != null) {
      await _routineRepo.upsertActiveWorkoutSet(
        exercise.workoutExerciseId!,
        newSet,
      );
    }
  }

  Future<void> _deleteSet(
    RoutineExerciseEntity exercise,
    RoutineSetEntity set,
  ) async {
    setState(() {
      exercise.setValueList.remove(set);
      for (int i = 0; i < exercise.setValueList.length; i++) {
        exercise.setValueList[i].setCount = i + 1;
      }
    });
    if (set.workoutSetId != null) {
      await _routineRepo.softDeleteWorkoutSet(set.workoutSetId!);
    }
    if (exercise.workoutExerciseId != null) {
      for (final s in exercise.setValueList) {
        await _routineRepo.upsertActiveWorkoutSet(
          exercise.workoutExerciseId!,
          s,
        );
      }
    }
  }

  Future<void> _onSetToggled(
    RoutineExerciseEntity exercise,
    RoutineSetEntity set,
  ) async {
    setState(() {});
    if (exercise.workoutExerciseId != null) {
      await _routineRepo.upsertActiveWorkoutSet(
        exercise.workoutExerciseId!,
        set,
      );
    }
    if (set.isCompleted) {
      final restSec = exercise.exerciseRestTime ?? 90;
      if (restSec > 0) {
        _restTimerController.start(restSec, label: exercise.exerciseName);
      }
    }
  }

  Future<void> _onSetUpdated(
    RoutineExerciseEntity exercise,
    RoutineSetEntity set,
  ) async {
    setState(() {});
    if (exercise.workoutExerciseId != null) {
      await _routineRepo.upsertActiveWorkoutSet(
        exercise.workoutExerciseId!,
        set,
      );
    }
  }

  void _showRestTimerBottomSheet(RoutineExerciseEntity exercise) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                title: const Text("Off"),
                onTap: () {
                  setState(() {
                    exercise.exerciseRestTime = 0;
                  });
                  Navigator.pop(context);
                },
              ),

              ListTile(
                title: const Text("30 sec"),
                onTap: () {
                  setState(() {
                    exercise.exerciseRestTime = 30;
                  });
                  Navigator.pop(context);
                },
              ),

              ListTile(
                title: const Text("60 sec"),
                onTap: () {
                  setState(() {
                    exercise.exerciseRestTime = 60;
                  });
                  Navigator.pop(context);
                },
              ),

              ListTile(
                title: const Text("90 sec"),
                onTap: () {
                  setState(() {
                    exercise.exerciseRestTime = 90;
                  });
                  Navigator.pop(context);
                },
              ),

              ListTile(
                title: const Text("120 sec"),
                onTap: () {
                  setState(() {
                    exercise.exerciseRestTime = 120;
                  });
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _finishWorkout() {
    final allSets = session.exerciseList.expand((e) => e.setValueList).toList();

    final hasWorkout = allSets.any(
      (set) =>
          set.isCompleted &&
          ((set.setWeight ?? 0) > 0 || (set.setRepsCount ?? 0) > 0),
    );

    if (!hasWorkout) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Workout"),

          content: const Text("You haven't completed any sets."),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutSavePage(
          duration: _elapsed,
          totalVolumeKg: _getTotalVolumeKg(),
          completedSets: _getCompletedSets(),
          totalSets: _getTotalSets(),
          session: session,
        ),
      ),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isRunning) return;
      _recalculateElapsed();
    });
  }

  void _pauseTimer() {
    setState(() {
      _isRunning = false;
      _pausedAt = DateTime.now();
    });
  }

  void _resumeTimer() {
    if (_pausedAt != null) {
      _pausedAccumulated += DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
    }
    setState(() {
      _isRunning = true;
    });
    _recalculateElapsed();
  }

  void _toggleExpanded(RoutineExerciseEntity exercise) {
    setState(() {
      if (_expandedExercises.contains(exercise.exerciseId)) {
        _expandedExercises.remove(exercise.exerciseId);
      } else {
        _expandedExercises.add(exercise.exerciseId);
      }
    });
  }

  void _pauseAndExit() {
    session.elapsedDuration = _elapsed;
    if (Navigator.canPop(context)) {
      Navigator.pop(context, session);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeLayoutPage()),
        (route) => false,
      );
    }
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");

    final hours = d.inHours;
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));

    if (hours > 0) {
      return "$hours hr $minutes min";
    }

    if (d.inMinutes > 0) {
      return "$minutes min $seconds s";
    }

    return "$seconds s";
  }

  int _getTotalSets() {
    return session.exerciseList.fold(
      0,
      (sum, exercise) => sum + exercise.setValueList.length,
    );
  }

  int _getCompletedSets() {
    return session.exerciseList.fold(
      0,
      (sum, exercise) =>
          sum + exercise.setValueList.where((e) => e.isCompleted).length,
    );
  }

  double _getTotalVolumeKg() {
    double total = 0;

    for (final exercise in session.exerciseList) {
      if (exercise.isSkipped) continue;
      for (final set in exercise.setValueList) {
        if (!set.isCompleted || set.setType == 'warmup') continue;
        final w = set.setWeight ?? 0;
        final r = set.setRepsCount ?? 0;
        if (w > 0 && r > 0) {
          total += w * r;
        }
      }
    }

    return total;
  }

  Future<void> _discardWorkout() async {
    final discard = await AppConfirmDialog.show(
      context,
      title: "Discard this workout?",
      message: "Your progress will not be saved.",
      confirmText: "Discard Workout",
    );

    if (discard) {
      _restTimerController.skip();
      if (session.workoutSessionId != null) {
        await _routineRepo.discardActiveWorkoutSession(
          session.workoutSessionId!,
        );
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeLayoutPage()),
        (route) => false,
      );
    }
  }

  Future<void> _swapExercise(int index, RoutineExerciseEntity oldEx) async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const ExercisePage(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
    if (result == null || result is! List<ExerciseEntity> || result.isEmpty) {
      return;
    }
    final picked = result.first;
    final replacement = RoutineExerciseEntity(
      exerciseId: picked.exerciseId,
      exerciseName: picked.exerciseName,
      exerciseImageUrl: picked.exerciseImageUrl,
      exerciseType: picked.exerciseType,
      exerciseBodyParts: picked.exerciseBodyParts,
      exerciseEquipments: picked.exerciseEquipments,
      exerciseRestTime: oldEx.exerciseRestTime ?? 90,
      restTimerEnabled: oldEx.restTimerEnabled,
      supersetGroup: oldEx.supersetGroup,
      setValueList: [
        RoutineSetEntity(setCount: 1, setWeight: 0, setRepsCount: 0),
      ],
    );
    if (session.workoutSessionId != null && oldEx.workoutExerciseId != null) {
      await _routineRepo.swapExerciseInActiveSession(
        oldEx.workoutExerciseId!,
        replacement,
        index + 1,
        session.workoutSessionId!,
      );
    }
    if (!mounted) return;
    setState(() {
      session.exerciseList[index] = replacement;
    });
    await _loadPreviousPerformanceForExercises([replacement]);
  }

  Future<void> _toggleSkipExercise(RoutineExerciseEntity ex) async {
    setState(() {
      ex.isSkipped = !ex.isSkipped;
    });
    if (ex.workoutExerciseId != null) {
      await _routineRepo.updateActiveWorkoutExerciseState(
        workoutExerciseId: ex.workoutExerciseId!,
        isSkipped: ex.isSkipped,
      );
    }
  }

  Future<void> _removeExercise(int index, RoutineExerciseEntity ex) async {
    setState(() {
      session.exerciseList.removeAt(index);
    });
    if (ex.workoutExerciseId != null) {
      await _routineRepo.removeExerciseFromActiveSession(
        ex.workoutExerciseId!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: WorkoutAppBar(
        title: session.routineName,
        onClose: _pauseAndExit,
        onFinish: _finishWorkout,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.all(16.w),
              itemCount: session.exerciseList.length + 2,
              separatorBuilder: (_, __) => SizedBox(height: 8.h),
              itemBuilder: (context, index) {
                /// Workout Summary
                if (index == 0) {
                  return WorkoutSummaryCard(
                    duration: _formatDuration(_elapsed),
                    volume: "${_getTotalVolumeKg().toStringAsFixed(0)} kg",
                    sets: "${_getCompletedSets()}/${_getTotalSets()}",
                    isRunning: _isRunning,
                    onDurationTap: () {
                      if (_isRunning) {
                        _pauseTimer();
                      } else {
                        _resumeTimer();
                      }
                    },
                  );
                }

                if (index == session.exerciseList.length + 1) {
                  return _buildBottomActions();
                }

                /// Exercise Card
                final exIndex = index - 1;
                final exercise = session.exerciseList[exIndex];
                final firstWeight = exercise.setValueList
                    .map((s) => s.setWeight ?? 0)
                    .firstWhere((w) => w > 0, orElse: () => 60.0);

                return ExerciseCard(
                  exercise: exercise,
                  onExpand: () => _toggleExpanded(exercise),
                  trailing: PopupMenuButton<String>(
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedMoreVertical,
                      size: 18.sp,
                      color: context.colors.onSurface,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'plates':
                          PlateCalculatorSheet.show(
                            context,
                            initialTargetKg: firstWeight,
                          );
                          break;
                        case 'swap':
                          _swapExercise(exIndex, exercise);
                          break;
                        case 'skip':
                          _toggleSkipExercise(exercise);
                          break;
                        case 'remove':
                          _removeExercise(exIndex, exercise);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'plates',
                        child: Text('Plate Calculator'),
                      ),
                      const PopupMenuItem(
                        value: 'swap',
                        child: Text('Swap Exercise'),
                      ),
                      PopupMenuItem(
                        value: 'skip',
                        child: Text(
                          exercise.isSkipped
                              ? 'Unskip Exercise'
                              : 'Skip Exercise',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'remove',
                        child: Text(
                          'Remove from Workout',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                  child: WorkoutExerciseBody(
                    exercise: exercise,
                    controllerManager: _controllerManager,
                    onNotesChanged: (value) {
                      exercise.exerciseNote = value;
                      if (exercise.workoutExerciseId != null) {
                        _routineRepo.updateActiveWorkoutExerciseState(
                          workoutExerciseId: exercise.workoutExerciseId!,
                          notes: value,
                        );
                      }
                    },
                    onRestTimerTap: () => _showRestTimerBottomSheet(exercise),
                    onAddSet: () => _addSet(exercise),
                    onSetToggled: (s) => _onSetToggled(exercise, s),
                    onSetUpdated: (s) => _onSetUpdated(exercise, s),
                    onDeleteSet: (s) => _deleteSet(exercise, s),
                  ),
                );
              },
            ),
          ),
          RestTimerBanner(controller: _restTimerController),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _addExercise,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text("Add Exercise"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text("Settings"),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: OutlinedButton(
                onPressed: _discardWorkout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text("Discard Workout"),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _addExercise() async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const ExercisePage(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );

    if (result != null && result is List<ExerciseEntity>) {
      final newExercises = result
          .map(
            (ex) => RoutineExerciseEntity(
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
              exerciseImageUrl: ex.exerciseImageUrl,
              exerciseType: ex.exerciseType,
              exerciseBodyParts: ex.exerciseBodyParts,
              exerciseEquipments: ex.exerciseEquipments,
              exerciseRestTime: 90,
              restTimerEnabled: true,
              setValueList: [
                RoutineSetEntity(setCount: 1, setWeight: 0, setRepsCount: 0),
              ],
            ),
          )
          .toList();

      if (session.workoutSessionId != null) {
        int order = session.exerciseList.length + 1;
        for (final ex in newExercises) {
          await _routineRepo.addExerciseToActiveSession(
            session.workoutSessionId!,
            ex,
            order++,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        session.exerciseList.addAll(newExercises);
      });
      await _loadPreviousPerformanceForExercises(newExercises);
    }
  }
}
