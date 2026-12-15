import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/domain/entities/home_dashboard_entity.dart';
import 'package:liftup/feature/home/presentation/bloc/home_cubit.dart';
import 'package:liftup/feature/home/presentation/bloc/home_state.dart';
import 'package:liftup/feature/home/presentation/widgets/comeback_prompt_card.dart';
import 'package:liftup/feature/home/presentation/widgets/muscle_recovery_section.dart';
import 'package:liftup/feature/home/presentation/widgets/pr_highlight_card.dart';
import 'package:liftup/feature/home/presentation/widgets/quick_weight_log_card.dart';
import 'package:liftup/feature/home/presentation/widgets/recent_workouts_section.dart';
import 'package:liftup/feature/home/presentation/widgets/todays_workout_card.dart';
import 'package:liftup/feature/home/presentation/widgets/weekly_goal_streak_section.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_history_detail_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_history_page.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_exercise_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_set_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_state.dart';
import 'package:liftup/feature/workout/presentation/pages/create_routine_page.dart';
import 'package:liftup/feature/workout/presentation/pages/routine_page.dart';
import 'package:liftup/feature/workout/presentation/pages/workout_session_page.dart';

class HomeWidget extends StatefulWidget {
  final VoidCallback? onOpenWorkoutTab;
  final VoidCallback? onOpenProfileTab;

  const HomeWidget({super.key, this.onOpenWorkoutTab, this.onOpenProfileTab});

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> {
  @override
  void initState() {
    super.initState();
    context.read<RoutineBloc>().add(LoadRoutine());
    context.read<HomeCubit>().loadDashboard();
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

  Future<void> _openWorkoutSession(WorkoutSessionEntity session) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WorkoutSessionPage(session: session)),
    );
    if (!mounted) return;
    context.read<HomeCubit>().loadDashboard();
    context.read<RoutineBloc>().add(LoadRoutine());
  }

  Future<void> _startRoutine(RoutineEntity routine) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    if (!mounted) return;
    await _openWorkoutSession(
      WorkoutSessionEntity(
        workoutSessionId: null,
        routineId: routine.routineId,
        routineName: routine.routineName,
        userId: userId == 0 ? 1 : userId,
        startTime: DateTime.now(),
        exerciseList: _cloneExercises(routine.workoutList ?? const []),
      ),
    );
  }

  Future<void> _quickStartEmpty() async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    if (!mounted) return;
    await _openWorkoutSession(
      WorkoutSessionEntity(
        workoutSessionId: null,
        routineId: 0,
        routineName: 'Empty Workout',
        userId: userId == 0 ? 1 : userId,
        startTime: DateTime.now(),
        exerciseList: [],
      ),
    );
  }

  Future<void> _startComebackWorkout(RoutineEntity? routine) async {
    if (routine == null) {
      await _quickStartEmpty();
      return;
    }
    final userId = (await SessionManager.getUserId()) ?? 1;
    if (!mounted) return;
    final cloned = _cloneExercises(routine.workoutList ?? const []);
    final lighterExercises = cloned.map((ex) {
      final lighterSets = ex.setValueList
          .take(2)
          .map((s) {
            final w = s.setWeight;
            final reducedWeight = (w != null && w > 0)
                ? ((w * 0.75) / 2.5).round() * 2.5
                : w;
            return RoutineSetEntity(
              setId: s.setId,
              setRoutineDetailId: s.setRoutineDetailId,
              setCount: s.setCount,
              setWeight: reducedWeight,
              setRepsCount: s.setRepsCount,
              setDistance: s.setDistance,
              setDuration: s.setDuration,
              prevSetWeight: s.prevSetWeight,
              prevRepsCount: s.prevRepsCount,
              prevSetDistance: s.prevSetDistance,
              prevSetDuration: s.prevSetDuration,
              setType: s.setType,
            );
          })
          .toList();
      return RoutineExerciseEntity(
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
        exerciseBodyParts: ex.exerciseBodyParts,
        exerciseEquipments: ex.exerciseEquipments,
        setValueList: lighterSets,
      );
    }).toList();

    await _openWorkoutSession(
      WorkoutSessionEntity(
        workoutSessionId: null,
        routineId: routine.routineId,
        routineName: 'Comeback · ${routine.routineName}',
        userId: userId == 0 ? 1 : userId,
        startTime: DateTime.now(),
        exerciseList: lighterExercises,
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final displayName = (firebaseUser?.displayName?.trim().isNotEmpty ?? false)
        ? firebaseUser!.displayName!
        : 'Athlete';

    return AppScaffold(
      body: SafeArea(
        child: BlocBuilder<RoutineBloc, RoutineState>(
          builder: (context, state) {
            final routines = state is RoutineLoaded
                ? state.routineList
                : const <RoutineEntity>[];

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                context.read<RoutineBloc>().add(LoadRoutine());
                await context.read<HomeCubit>().loadDashboard();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Greeting Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: widget.onOpenProfileTab,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.sm.r,
                              ),
                              child: Image.asset(
                                isDark
                                    ? 'assets/images/logo_black_bg.png'
                                    : 'assets/images/logo_white_bg.png',
                                height: 40.h,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 12.sp,
                                  color: context.app.textSecondary,
                                ),
                              ),
                              Text(
                                displayName,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: context.app.card,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: context.app.border),
                        ),
                        child: Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedFire,
                              size: 16.sp,
                              color: AppColors.secondary,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              'Active',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: context.colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 20.h),

                  // Today's Workout Card + Weekly Goal, Streak & Activity Strip
                  BlocBuilder<HomeCubit, HomeState>(
                    builder: (context, homeState) {
                      final dashboard = homeState is HomeLoaded
                          ? homeState.dashboard
                          : null;
                      final plan =
                          dashboard?.todayWorkout ?? const TodayWorkoutPlan();
                      return Column(
                        children: [
                          if (homeState is HomeError) ...[
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 10.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(
                                  color: AppColors.error.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Could not refresh dashboard stats.',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => context
                                        .read<HomeCubit>()
                                        .loadDashboard(),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 12.h),
                          ],
                          if (dashboard != null &&
                              dashboard.comebackPrompt.isVisible) ...[
                            ComebackPromptCard(
                              prompt: dashboard.comebackPrompt,
                              onStartComeback: _startComebackWorkout,
                              onDismiss: () {
                                context
                                    .read<HomeCubit>()
                                    .dismissComebackPrompt();
                              },
                            ),
                            SizedBox(height: 14.h),
                          ],
                          TodaysWorkoutCard(
                            plan: plan,
                            onResumeWorkout: () {
                              if (plan.activeSession != null) {
                                _openWorkoutSession(plan.activeSession!);
                              }
                            },
                            onStartRoutine: _startRoutine,
                            onQuickStartEmpty: _quickStartEmpty,
                          ),
                          SizedBox(height: 14.h),
                          if (dashboard != null) ...[
                            WeeklyGoalStreakSection(
                              stats: dashboard.weeklyStats,
                              onUpdateSettings: (goal, startDay) {
                                context.read<HomeCubit>().updateWeeklySettings(
                                  weeklyGoal: goal,
                                  weekStartDay: startDay,
                                );
                              },
                            ),
                            SizedBox(height: 14.h),
                            QuickWeightLogCard(
                              summary: dashboard.bodyWeight,
                              onLogWeight: (weight, unit) => context
                                  .read<HomeCubit>()
                                  .logBodyWeight(weight: weight, unit: unit),
                            ),
                            if (dashboard.muscleRecovery.isNotEmpty) ...[
                              SizedBox(height: 14.h),
                              MuscleRecoverySection(
                                items: dashboard.muscleRecovery,
                              ),
                            ],
                            if (dashboard.prHighlight != null) ...[
                              SizedBox(height: 14.h),
                              PrHighlightCard(
                                highlight: dashboard.prHighlight!,
                                weightUnit: dashboard.bodyWeight.weightUnit,
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => WorkoutHistoryDetailPage(
                                        workoutSessionId: dashboard
                                            .prHighlight!
                                            .workoutSessionId,
                                      ),
                                    ),
                                  );
                                  if (context.mounted) {
                                    context.read<HomeCubit>().loadDashboard();
                                  }
                                },
                              ),
                            ],
                            if (dashboard.recentWorkouts.isNotEmpty) ...[
                              SizedBox(height: 18.h),
                              RecentWorkoutsSection(
                                workouts: dashboard.recentWorkouts,
                                weightUnit: dashboard.bodyWeight.weightUnit,
                                onTapWorkout: (sessionId) async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => WorkoutHistoryDetailPage(
                                        workoutSessionId: sessionId,
                                      ),
                                    ),
                                  );
                                  if (context.mounted) {
                                    context.read<HomeCubit>().loadDashboard();
                                  }
                                },
                                onTapViewAll: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const WorkoutHistoryPage(),
                                    ),
                                  );
                                  if (context.mounted) {
                                    context.read<HomeCubit>().loadDashboard();
                                  }
                                },
                              ),
                            ],
                          ],
                        ],
                      );
                    },
                  ),

                  SizedBox(height: 18.h),

                  // Quick Actions
                  Text(
                    'Quick Actions',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionTile(
                          icon: HugeIcons.strokeRoundedPlusSign,
                          title: 'New Routine',
                          subtitle: 'Build custom split',
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CreateRoutinePage(),
                              ),
                            );
                            if (context.mounted) {
                              context.read<RoutineBloc>().add(LoadRoutine());
                              context.read<HomeCubit>().loadDashboard();
                            }
                          },
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _ActionTile(
                          icon: HugeIcons.strokeRoundedAnalytics01,
                          title: 'All Workouts',
                          subtitle: 'View & start plans',
                          onTap: widget.onOpenWorkoutTab ?? () {},
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 22.h),

                  // Your Routines Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Your Routines',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (routines.isNotEmpty)
                        GestureDetector(
                          onTap: widget.onOpenWorkoutTab,
                          child: Text(
                            'See all',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: context.colors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 10.h),

                  if (state is RoutineLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (routines.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20.w),
                      decoration: BoxDecoration(
                        color: context.app.card,
                        borderRadius: BorderRadius.circular(AppRadius.lg.r),
                        border: Border.all(color: context.app.border),
                      ),
                      child: Column(
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedDumbbell01,
                            size: 28.sp,
                            color: context.colors.primary,
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            'No routines yet',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            'Create your first workout routine to get started.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.app.textSecondary,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: routines
                          .take(3)
                          .map(
                            (routine) => Padding(
                              padding: EdgeInsets.only(bottom: 10.h),
                              child: _RoutinePreviewCard(
                                routine: routine,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RoutinePage(
                                        routineId: routine.routineId,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          )
                          .toList(),
                    ),

                  SizedBox(height: 16.h),
                ],
              ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: context.app.card,
          borderRadius: BorderRadius.circular(AppRadius.lg.r),
          border: Border.all(color: context.app.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36.w,
              height: 36.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm.r),
              ),
              child: HugeIcon(
                icon: icon,
                size: 18.sp,
                color: context.colors.primary,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.app.textSecondary,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutinePreviewCard extends StatelessWidget {
  final RoutineEntity routine;
  final VoidCallback onTap;

  const _RoutinePreviewCard({required this.routine, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final exerciseCount = routine.workoutList?.length ?? 0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: context.app.card,
          borderRadius: BorderRadius.circular(AppRadius.lg.r),
          border: Border.all(color: context.app.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md.r),
              ),
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedDumbbell01,
                size: 20.sp,
                color: context.colors.primary,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    routine.routineName,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '$exerciseCount exercises',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.app.textSecondary,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
            HugeIcon(
              icon: HugeIcons.strokeRoundedArrowRight01,
              size: 18.sp,
              color: context.app.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
