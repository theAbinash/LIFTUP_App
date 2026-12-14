import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_detail_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_detail_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_detail_state.dart';
import 'package:liftup/feature/workout/presentation/pages/create_routine_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_session_page.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/exercise_card.dart';
import 'package:liftup/feature/workout/presentation/widgets/exercise/routine_exercise_body.dart';
import 'package:muscle_selector/muscle_selector.dart';

class RoutinePage extends StatefulWidget {
  final int routineId;
  const RoutinePage({super.key, required this.routineId});

  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  @override
  void initState() {
    super.initState();
    context.read<RoutineDetailBloc>().add(LoadRoutineDetail(widget.routineId));
  }

  List<RoutineExerciseEntity> _cloneExercises(
    List<RoutineExerciseEntity> source,
  ) {
    return source
        .map(
          (ex) => RoutineExerciseEntity(
            workoutId: ex.workoutId,
            exerciseId: ex.exerciseId,
            exerciseName: ex.exerciseName,
            exerciseImageUrl: ex.exerciseImageUrl,
            routineID: ex.routineID,
            routineName: ex.routineName,
            exerciseNote: ex.exerciseNote,
            exerciseRestTime: ex.exerciseRestTime,
            restTimerEnabled: ex.restTimerEnabled,
            exerciseSeqNo: ex.exerciseSeqNo,
            supersetGroup: ex.supersetGroup,
            exerciseType: ex.exerciseType,
            exerciseBodyParts: List<String>.from(ex.exerciseBodyParts),
            exerciseEquipments: List<String>.from(ex.exerciseEquipments),
            setValueList: ex.setValueList
                .map(
                  (s) => RoutineSetEntity(
                    setId: s.setId,
                    setRoutineDetailId: s.setRoutineDetailId,
                    setCount: s.setCount,
                    setWeight: s.setWeight,
                    setRepsCount: s.setRepsCount,
                    setDistance: s.setDistance,
                    setDuration: s.setDuration,
                    prevSetWeight: s.prevSetWeight,
                    prevRepsCount: s.prevRepsCount,
                    prevSetDistance: s.prevSetDistance,
                    prevSetDuration: s.prevSetDuration,
                    setType: s.setType,
                  ),
                )
                .toList(),
          ),
        )
        .toList();
  }

  Future<void> _startRoutine(RoutineEntity routine) async {
    HapticFeedback.mediumImpact();
    final userId = (await SessionManager.getUserId()) ?? 1;
    if (!mounted) return;
    final session = WorkoutSessionEntity(
      workoutSessionId: null,
      routineId: routine.routineId,
      routineName: routine.routineName,
      exerciseList: _cloneExercises(routine.workoutList ?? const []),
      startTime: DateTime.now(),
      userId: userId == 0 ? 1 : userId,
    );

    final returned = await Navigator.push<WorkoutSessionEntity>(
      context,
      MaterialPageRoute(builder: (_) => WorkoutSessionPage(session: session)),
    );
    if (returned != null && !returned.isCompleted && mounted) {
      Navigator.pop(context, returned);
    }
  }

  Future<void> _openEdit(RoutineEntity routine) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateRoutinePage(existingRoutine: routine),
      ),
    );
    if (mounted) {
      context.read<RoutineDetailBloc>().add(
        LoadRoutineDetail(widget.routineId),
      );
    }
  }

  List<String> _getMappedMuscleGroups(List<RoutineExerciseEntity> workoutList) {
    final Set<String> targetGroups = {};
    for (final exercise in workoutList) {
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

  int _estimateDurationMinutes(RoutineEntity routine) {
    final exercises = routine.workoutList ?? const [];
    int totalSeconds = 0;
    for (final ex in exercises) {
      final sets = ex.setValueList.length;
      final rest = ex.restTimerEnabled ? (ex.exerciseRestTime ?? 90) : 60;
      totalSeconds += (sets * 45) + (sets > 1 ? (sets - 1) * rest : 0);
    }
    return (totalSeconds / 60).ceil().clamp(5, 180);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 56.h;
    final bottomBarHeight = MediaQuery.of(context).padding.bottom + 74.h;

    return AppScaffold(
      body: BlocBuilder<RoutineDetailBloc, RoutineDetailState>(
        builder: (context, state) {
          if (state is RoutineDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is! RoutineDetailLoaded) {
            return const SizedBox.shrink();
          }

          final routine = state.routine;
          final workouts = routine.workoutList ?? const [];
          final totalSets = workouts.fold<int>(
            0,
            (sum, w) => sum + w.setValueList.length,
          );
          final estMinutes = _estimateDurationMinutes(routine);
          final muscles = workouts
              .expand((w) => w.exerciseBodyParts)
              .map((m) => m.trim())
              .where((m) => m.isNotEmpty)
              .toSet()
              .toList();

          return Stack(
            children: [
              // Full-bleed scrollable canvas passing behind frosted top & bottom bars
              ListView(
                padding: EdgeInsets.fromLTRB(
                  16.w,
                  headerHeight + 12.h,
                  16.w,
                  bottomBarHeight + 20.h,
                ),
                children: [
                  // Hero Title & Summary Card
                  Container(
                    padding: EdgeInsets.all(18.w),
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
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          routine.routineName,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (routine.createdPersonName != null &&
                            routine.createdPersonName!.trim().isNotEmpty) ...[
                          SizedBox(height: 4.h),
                          Text(
                            'By ${routine.createdPersonName}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.app.textSecondary,
                            ),
                          ),
                        ],
                        SizedBox(height: 14.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: [
                            _StatChip(
                              icon: HugeIcons.strokeRoundedDumbbell01,
                              label:
                                  '${workouts.length} ${workouts.length == 1 ? 'Exercise' : 'Exercises'}',
                            ),
                            _StatChip(
                              icon: HugeIcons.strokeRoundedLayers01,
                              label:
                                  '$totalSets ${totalSets == 1 ? 'Set' : 'Sets'}',
                            ),
                            _StatChip(
                              icon: HugeIcons.strokeRoundedTimer01,
                              label: '~$estMinutes min',
                            ),
                          ],
                        ),
                        if (muscles.isNotEmpty || workouts.isNotEmpty) ...[
                          SizedBox(height: 12.h),
                          Divider(
                            height: 1,
                            thickness: 0.6,
                            color: context.app.border.withValues(alpha: 0.6),
                          ),
                          SizedBox(height: 12.h),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 88.w,
                                height: 88.w,
                                padding: EdgeInsets.all(6.w),
                                decoration: BoxDecoration(
                                  color: context.app.border.withValues(
                                    alpha: 0.22,
                                  ),
                                  borderRadius: BorderRadius.circular(14.r),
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
                                        _getMappedMuscleGroups(workouts),
                                  ),
                                ),
                              ),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Target Muscles',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: context.app.textSecondary,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.4,
                                          ),
                                    ),
                                    SizedBox(height: 8.h),
                                    if (muscles.isEmpty)
                                      Text(
                                        'No muscle tags mapped',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: context.app.textSecondary,
                                            ),
                                      )
                                    else
                                      Wrap(
                                        spacing: 6.w,
                                        runSpacing: 6.h,
                                        children: muscles
                                            .map(
                                              (m) => Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 9.w,
                                                  vertical: 4.h,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: context.colors.primary
                                                      .withValues(alpha: 0.10),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        8.r,
                                                      ),
                                                ),
                                                child: Text(
                                                  m,
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: context
                                                            .colors
                                                            .primary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  SizedBox(height: 20.h),

                  // Exercises Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Exercises (${workouts.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),

                  // Exercise Cards
                  ...workouts.map((workout) {
                    final isSuperset = workout.supersetGroup != null;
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
                                  'Superset ${workout.supersetGroup}',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ExerciseCard(
                            exercise: workout,
                            onExpand: () {},
                            child: RoutineExerciseBody(exercise: workout),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),

              // Floating Translucent Top Header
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
                        12.w,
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
                            onPressed: () => Navigator.pop(context),
                            icon: HugeIcon(
                              icon: HugeIcons.strokeRoundedArrowLeft01,
                              size: 20.sp,
                              color: context.colors.onSurface,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Routine',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _openEdit(routine),
                            style: TextButton.styleFrom(
                              foregroundColor: context.colors.primary,
                              padding: EdgeInsets.symmetric(horizontal: 10.w),
                            ),
                            child: const Text(
                              'Edit',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Floating Translucent Bottom Start CTA
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        16.w,
                        10.h,
                        16.w,
                        MediaQuery.of(context).padding.bottom + 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor.withValues(
                          alpha: isDark ? 0.80 : 0.86,
                        ),
                        border: Border(
                          top: BorderSide(
                            color: context.app.border.withValues(alpha: 0.45),
                            width: 0.6,
                          ),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 46.h,
                        child: ElevatedButton.icon(
                          onPressed: () => _startRoutine(routine),
                          icon: HugeIcon(
                            icon: HugeIcons.strokeRoundedPlay,
                            size: 18.sp,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Start Routine',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.colors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final dynamic icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: context.app.border.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HugeIcon(icon: icon, size: 14.sp, color: context.colors.primary),
          SizedBox(width: 5.w),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
