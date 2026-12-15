import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_card.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/rest_timer_picker.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/workout_exercise_body.dart';
import 'package:liftup/feature/workout/presentation/widgets/plate_calculator_sheet.dart';
import 'package:liftup/feature/workout/presentation/widgets/rest_timer_banner.dart';
import 'package:liftup/injection_container.dart' as di;
import 'package:muscle_selector/muscle_selector.dart';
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
    final raw =
        DateTime.now().difference(session.startTime) - _pausedAccumulated;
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
    RestTimerPicker.show(
      context,
      currentEnabled: exercise.restTimerEnabled,
      currentSeconds: exercise.exerciseRestTime,
      onChanged: (enabled, seconds) {
        setState(() {
          exercise.restTimerEnabled = enabled;
          exercise.exerciseRestTime = enabled ? (seconds ?? 90) : 0;
        });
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
    _pauseTimer();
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
      return "${hours}h ${minutes}m";
    }

    if (d.inMinutes > 0) {
      return "${minutes}m ${seconds}s";
    }

    return "${seconds}s";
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
      await _routineRepo.removeExerciseFromActiveSession(ex.workoutExerciseId!);
    }
  }

  void _openSessionExerciseSheet(
    int exIndex,
    RoutineExerciseEntity exercise,
    double firstWeight,
  ) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        return ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: sheetCtx.app.card.withValues(
                  alpha: isDark ? 0.92 : 0.96,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.6),
                    width: 0.8,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                      if ((exercise.exerciseName ?? '').trim().isNotEmpty) ...[
                        SizedBox(height: 14.h),
                        Text(
                          exercise.exerciseName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                      SizedBox(height: 14.h),
                      Container(
                        decoration: BoxDecoration(
                          color: sheetCtx.app.border.withValues(
                            alpha: isDark ? 0.25 : 0.28,
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SessionSheetTile(
                              icon: HugeIcons.strokeRoundedDumbbell01,
                              title: 'Plate Calculator',
                              subtitle: 'Calculate barbell plates per side',
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                PlateCalculatorSheet.show(
                                  context,
                                  initialTargetKg: firstWeight,
                                );
                              },
                            ),
                            Divider(
                              height: 0.6,
                              thickness: 0.6,
                              indent: 52.w,
                              color: sheetCtx.app.border.withValues(alpha: 0.6),
                            ),
                            _SessionSheetTile(
                              icon: HugeIcons.strokeRoundedExchange01,
                              title: 'Swap Exercise',
                              subtitle: 'Replace only for this workout',
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                _swapExercise(exIndex, exercise);
                              },
                            ),
                            Divider(
                              height: 0.6,
                              thickness: 0.6,
                              indent: 52.w,
                              color: sheetCtx.app.border.withValues(alpha: 0.6),
                            ),
                            _SessionSheetTile(
                              icon: exercise.isSkipped
                                  ? HugeIcons.strokeRoundedView
                                  : HugeIcons.strokeRoundedViewOff,
                              title: exercise.isSkipped
                                  ? 'Unskip Exercise'
                                  : 'Skip Exercise',
                              subtitle: exercise.isSkipped
                                  ? 'Resume tracking sets'
                                  : 'Skip for this session only',
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                _toggleSkipExercise(exercise);
                              },
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _SessionSheetTile(
                          icon: HugeIcons.strokeRoundedDelete02,
                          title: 'Remove from Workout',
                          color: AppColors.error,
                          showChevron: false,
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            Navigator.pop(sheetCtx);
                            _removeExercise(exIndex, exercise);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<String> _getMappedMuscleGroups(List<RoutineExerciseEntity> workoutList) {
    final Set<String> targetGroups = {};
    for (final exercise in workoutList) {
      if (exercise.isSkipped) continue;
      for (final part in exercise.exerciseBodyParts) {
        switch (part.trim().toUpperCase()) {
          case 'BICEPS':
            targetGroups.add('biceps');
            break;
          case 'TRICEPS':
            targetGroups.add('triceps');
            break;
          case 'CHEST':
            targetGroups.add('chest');
            break;
          case 'SHOULDERS':
            targetGroups.add('shoulders');
            break;
          case 'BACK':
            targetGroups.addAll([
              'lats',
              'upper_back',
              'lower_back',
              'trapezius',
            ]);
            break;
          case 'LATS':
            targetGroups.add('lats');
            break;
          case 'ABS':
          case 'CORE':
            targetGroups.addAll(['abs', 'obliques']);
            break;
          case 'LEGS':
            targetGroups.addAll(['quads', 'harmstrings', 'calves', 'glutes']);
            break;
          case 'QUADS':
            targetGroups.add('quads');
            break;
          case 'HAMSTRINGS':
            targetGroups.add('harmstrings');
            break;
          case 'CALVES':
            targetGroups.add('calves');
            break;
          case 'GLUTES':
            targetGroups.add('glutes');
            break;
          case 'FOREARMS':
            targetGroups.add('forearm');
            break;
          case 'NECK':
            targetGroups.add('neck');
            break;
          case 'TRAPS':
            targetGroups.add('trapezius');
            break;
        }
      }
    }
    return targetGroups.toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 58.h;
    final totalSets = _getTotalSets();
    final completedSets = _getCompletedSets();
    final progress = totalSets > 0 ? (completedSets / totalSets) : 0.0;

    return AppScaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            // Full-bleed scrollable workout list passing behind frosted header
            Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      16.w,
                      headerHeight + 12.h,
                      16.w,
                      28.h,
                    ),
                    itemCount: session.exerciseList.length + 2,
                    separatorBuilder: (_, __) => SizedBox(height: 4.h),
                    itemBuilder: (context, index) {
                      // Live Stats Card
                      if (index == 0) {
                        return Container(
                          margin: EdgeInsets.only(bottom: 10.h),
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            color: context.app.card,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(
                              color: context.app.border.withValues(
                                alpha: isDark ? 0.7 : 0.85,
                              ),
                              width: 0.8,
                            ),
                            boxShadow: isDark
                                ? null
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.04,
                                      ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10.r),
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        if (_isRunning) {
                                          _pauseTimer();
                                        } else {
                                          _resumeTimer();
                                        }
                                      },
                                      child: _SessionMetric(
                                        label: _isRunning
                                            ? 'Duration'
                                            : 'Paused',
                                        value: _formatDuration(_elapsed),
                                        accent: _isRunning
                                            ? context.colors.primary
                                            : AppColors.warning,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 0.8,
                                    height: 30.h,
                                    color: context.app.border,
                                  ),
                                  Expanded(
                                    child: _SessionMetric(
                                      label: 'Volume',
                                      value:
                                          '${_getTotalVolumeKg().toStringAsFixed(0)} kg',
                                    ),
                                  ),
                                  Container(
                                    width: 0.8,
                                    height: 30.h,
                                    color: context.app.border,
                                  ),
                                  Expanded(
                                    child: _SessionMetric(
                                      label: 'Sets',
                                      value: '$completedSets/$totalSets',
                                    ),
                                  ),
                                  if (session.exerciseList.isNotEmpty) ...[
                                    Container(
                                      width: 0.8,
                                      height: 30.h,
                                      color: context.app.border,
                                    ),
                                    SizedBox(width: 10.w),
                                    Container(
                                      width: 48.w,
                                      height: 48.w,
                                      padding: EdgeInsets.all(3.w),
                                      decoration: BoxDecoration(
                                        color: context.app.border.withValues(
                                          alpha: 0.22,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          12.r,
                                        ),
                                      ),
                                      child: AbsorbPointer(
                                        child: MusclePickerMap(
                                          map: Maps.BODY,
                                          onChanged: (_) {},
                                          isEditing: true,
                                          selectedColor: context.colors.primary,
                                          strokeColor: context.app.textSecondary
                                              .withValues(alpha: 0.55),
                                          initialSelectedGroups:
                                              _getMappedMuscleGroups(
                                                session.exerciseList,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              SizedBox(height: 12.h),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4.r),
                                child: LinearProgressIndicator(
                                  value: progress.clamp(0.0, 1.0),
                                  minHeight: 4.h,
                                  backgroundColor: context.app.border
                                      .withValues(alpha: 0.45),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    completedSets == totalSets && totalSets > 0
                                        ? AppColors.success
                                        : context.colors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      if (index == session.exerciseList.length + 1) {
                        return _buildBottomActions();
                      }

                      // Exercise Card
                      final exIndex = index - 1;
                      final exercise = session.exerciseList[exIndex];
                      final isSuperset = exercise.supersetGroup != null;
                      final firstWeight = exercise.setValueList
                          .map((s) => s.setWeight ?? 0)
                          .firstWhere((w) => w > 0, orElse: () => 60.0);

                      return Container(
                        decoration: isSuperset
                            ? BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: context.colors.primary,
                                    width: 3,
                                  ),
                                ),
                              )
                            : null,
                        padding: isSuperset
                            ? EdgeInsets.only(left: 8.w)
                            : EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isSuperset)
                              Padding(
                                padding: EdgeInsets.only(bottom: 6.h),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 3.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.colors.primary.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                  child: Text(
                                    'Superset ${exercise.supersetGroup}',
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ExerciseCard(
                              exercise: exercise,
                              onExpand: () => _toggleExpanded(exercise),
                              trailing: IconButton(
                                onPressed: () => _openSessionExerciseSheet(
                                  exIndex,
                                  exercise,
                                  firstWeight,
                                ),
                                icon: HugeIcon(
                                  icon: HugeIcons.strokeRoundedMoreVertical,
                                  size: 20.sp,
                                  color: context.app.textSecondary,
                                ),
                                splashRadius: 20,
                              ),
                              child: WorkoutExerciseBody(
                                exercise: exercise,
                                controllerManager: _controllerManager,
                                onNotesChanged: (value) {
                                  exercise.exerciseNote = value;
                                  if (exercise.workoutExerciseId != null) {
                                    _routineRepo
                                        .updateActiveWorkoutExerciseState(
                                          workoutExerciseId:
                                              exercise.workoutExerciseId!,
                                          notes: value,
                                        );
                                  }
                                },
                                onRestTimerTap: () =>
                                    _showRestTimerBottomSheet(exercise),
                                onAddSet: () => _addSet(exercise),
                                onSetToggled: (s) => _onSetToggled(exercise, s),
                                onSetUpdated: (s) => _onSetUpdated(exercise, s),
                                onDeleteSet: (s) => _deleteSet(exercise, s),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                RestTimerBanner(controller: _restTimerController),
              ],
            ),

            // Floating Translucent Top Bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      8.w,
                      topPadding + 6.h,
                      14.w,
                      8.h,
                    ),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor.withValues(
                        alpha: isDark ? 0.78 : 0.84,
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: context.app.border.withValues(alpha: 0.45),
                          width: 0.6,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Minimize Workout',
                          onPressed: _pauseAndExit,
                          icon: HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowDown01,
                            size: 20.sp,
                            color: context.colors.onSurface,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                session.routineName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                _formatDuration(_elapsed),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _isRunning
                                      ? context.colors.primary
                                      : AppColors.warning,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            _finishWorkout();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: Size(72.w, 34.h),
                            padding: EdgeInsets.symmetric(horizontal: 14.w),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                          ),
                          child: const Text(
                            'Finish',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    return Padding(
      padding: EdgeInsets.only(top: 6.h),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: ElevatedButton.icon(
              onPressed: _addExercise,
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedAdd01,
                size: 18.sp,
                color: context.colors.primary,
              ),
              label: Text(
                'Add Exercise',
                style: TextStyle(
                  color: context.colors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.primary.withValues(alpha: 0.12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ),
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            height: 42.h,
            child: TextButton.icon(
              onPressed: _discardWorkout,
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedDelete02,
                size: 16.sp,
                color: AppColors.error,
              ),
              label: const Text(
                'Discard Workout',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.error.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ),
          ),
        ],
      ),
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

class _SessionMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;

  const _SessionMetric({required this.label, required this.value, this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: context.app.textSecondary,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: accent ?? context.colors.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SessionSheetTile extends StatelessWidget {
  final dynamic icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final bool showChevron;
  final VoidCallback onTap;

  const _SessionSheetTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.color,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = color ?? context.colors.onSurface;
    final iconBg = color != null
        ? color!.withValues(alpha: 0.14)
        : context.colors.primary.withValues(alpha: 0.12);
    final iconColor = color ?? context.colors.primary;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Row(
          children: [
            Container(
              width: 34.w,
              height: 34.w,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10.r),
              ),
              alignment: Alignment.center,
              child: HugeIcon(icon: icon, size: 17.sp, color: iconColor),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 1.h),
                    Text(
                      subtitle!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: context.app.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (showChevron)
              HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                size: 16.sp,
                color: context.app.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}
