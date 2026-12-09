import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/app_radius.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/presentation/widgets/animated_fitness_card.dart';
import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_state.dart';
import 'package:liftup/feature/workout/presentation/pages/create_routine_page.dart';
import 'package:liftup/feature/workout/presentation/pages/routine_page.dart';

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

            return SingleChildScrollView(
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

                  // Hero Training Card
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.lg.r),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary,
                          AppColors.primary.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                "TODAY'S FOCUS",
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedDumbbell01,
                              size: 24.sp,
                              color: Colors.white,
                            ),
                          ],
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          'Ready to Crush\nYour Next Session?',
                          style: TextStyle(
                            fontSize: 21.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.25,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Log every set, track volume, and beat your PRs.',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        SizedBox(height: 16.h),
                        ElevatedButton.icon(
                          onPressed: widget.onOpenWorkoutTab,
                          icon: HugeIcon(
                            icon: HugeIcons.strokeRoundedPlay,
                            size: 16.sp,
                            color: AppColors.primary,
                          ),
                          label: Text(
                            'Start Workout',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(
                              horizontal: 18.w,
                              vertical: 10.h,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24.r),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 18.h),

                  // Animated Activity & Capacity Card
                  const AnimatedFitnessCard(),

                  SizedBox(height: 18.h),

                  // Quick Stats Row
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: HugeIcons.strokeRoundedDumbbell01,
                          iconColor: AppColors.primary,
                          label: 'Routines',
                          value: '${routines.length}',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _StatCard(
                          icon: HugeIcons.strokeRoundedTarget02,
                          iconColor: AppColors.success,
                          label: 'Weekly Goal',
                          value: '5 Days',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _StatCard(
                          icon: HugeIcons.strokeRoundedActivity01,
                          iconColor: AppColors.secondary,
                          label: 'Focus',
                          value: 'Strength',
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 22.h),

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
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final List<List<dynamic>> icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: context.app.card,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        border: Border.all(color: context.app.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HugeIcon(icon: icon, size: 18.sp, color: iconColor),
          SizedBox(height: 10.h),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 15.sp,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.app.textSecondary,
              fontSize: 11.sp,
            ),
          ),
        ],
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
