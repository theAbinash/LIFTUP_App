import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:liftup/core/theme/app_colors.dart';
import 'package:liftup/core/theme/theme_extensions.dart';
import 'package:liftup/core/widgets/app_scaffold.dart';
import 'package:liftup/feature/home/presentation/pages/home_layout_page.dart';
import 'package:liftup/feature/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:liftup/feature/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:liftup/feature/onboarding/presentation/widgets/onboarding_option_card.dart';
import 'package:liftup/feature/onboarding/presentation/widgets/onboarding_progress_header.dart';
import 'package:liftup/feature/onboarding/presentation/widgets/plan_building_view.dart';
import 'package:liftup/feature/onboarding/presentation/widgets/workout_plan_preview_view.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_bloc.dart';
import 'package:liftup/feature/workout/presentation/bloc/routine_event.dart';
import 'package:liftup/injection_container.dart' as di;

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<OnboardingCubit>(),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatelessWidget {
  const _OnboardingView();

  void _goToHome(BuildContext context) {
    try {
      context.read<RoutineBloc>().add(LoadRoutine());
    } catch (_) {}
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeLayoutPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listener: (context, state) {
        if (state.phase == OnboardingPhase.saved) {
          _goToHome(context);
        }
      },
      builder: (context, state) {
        final cubit = context.read<OnboardingCubit>();

        return AppScaffold(
          body: switch (state.phase) {
            OnboardingPhase.generating => const PlanBuildingView(),
            OnboardingPhase.preview || OnboardingPhase.saving =>
              state.generatedPlan != null
                  ? WorkoutPlanPreviewView(
                      plan: state.generatedPlan!,
                      isSaving: state.phase == OnboardingPhase.saving,
                      onBack: cubit.previousStep,
                      onRegenerate: cubit.generatePlan,
                      onSaveAndStart: cubit.saveAndFinish,
                    )
                  : const PlanBuildingView(),
            OnboardingPhase.error => _ErrorView(
              message: state.errorMessage ?? 'Something went wrong.',
              onRetry: () => cubit.generatePlan(),
              onOfflineFallback: () =>
                  cubit.generatePlan(allowOfflineFallback: true),
              onBack: cubit.previousStep,
            ),
            OnboardingPhase.questionnaire || OnboardingPhase.saved =>
              _QuestionnaireBody(state: state),
          },
        );
      },
    );
  }
}

class _QuestionnaireBody extends StatelessWidget {
  final OnboardingState state;

  const _QuestionnaireBody({required this.state});

  static const _goals = [
    (title: 'Build Muscle', sub: 'Hypertrophy & lean mass', icon: HugeIcons.strokeRoundedDumbbell01),
    (title: 'Lose Fat', sub: 'High-output conditioning & tone', icon: HugeIcons.strokeRoundedFire),
    (title: 'Increase Strength', sub: 'Heavy compound lifts & PRs', icon: HugeIcons.strokeRoundedChampion),
    (title: 'General Fitness', sub: 'Balanced mobility, cardio & strength', icon: HugeIcons.strokeRoundedActivity01),
  ];

  static const _levels = [
    (title: 'Beginner', sub: '0–6 months consistent lifting', icon: HugeIcons.strokeRoundedUser),
    (title: 'Intermediate', sub: '6 months – 2 years training', icon: HugeIcons.strokeRoundedTrendingUp),
    (title: 'Advanced', sub: '2+ years structured programming', icon: HugeIcons.strokeRoundedAward01),
  ];

  static const _equipmentOptions = [
    (title: 'Full Gym', sub: 'Barbells, dumbbells, cables & machines', icon: HugeIcons.strokeRoundedDumbbell01),
    (title: 'Dumbbells Only', sub: 'Versatile free-weight home setup', icon: HugeIcons.strokeRoundedWeightScale01),
    (title: 'Barbell & Rack', sub: 'Squat rack, bench & barbell plates', icon: HugeIcons.strokeRoundedLayers01),
    (title: 'Cable & Machines', sub: 'Guided resistance & cable stacks', icon: HugeIcons.strokeRoundedSettings01),
    (title: 'Bodyweight', sub: 'Minimal or zero equipment', icon: HugeIcons.strokeRoundedBodyPartMuscle),
  ];

  static const _injuries = [
    'None',
    'Lower Back',
    'Knees',
    'Shoulders',
    'Wrists / Elbows',
    'Neck / Upper Back',
  ];

  (String title, String subtitle) _stepHeading(int step) {
    switch (step) {
      case 0:
        return ('What is your main goal?', 'We will tailor volume and rep ranges around this.');
      case 1:
        return ('Your training experience?', 'Helps us pick exercise complexity and weekly sets.');
      case 2:
        return ('How many days per week?', 'Choose a schedule you can hit consistently.');
      case 3:
        return ('Session duration?', 'We will pace exercise count and rest timers to fit.');
      case 4:
        return ('Equipment you have access to?', 'Select all that apply — only matching exercises are chosen.');
      case 5:
      default:
        return ('Any injuries or limitations?', 'Optional — helps avoid aggravating sensitive joints.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.of(context).padding.top;
    final headerHeight = topPadding + 74.h;
    final bottomHeight = MediaQuery.of(context).padding.bottom + 76.h;
    final (heading, subheading) = _stepHeading(state.currentStep);
    final isLast = state.currentStep == OnboardingState.totalSteps - 1;

    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.fromLTRB(
            18.w,
            headerHeight + 16.h,
            18.w,
            bottomHeight + 16.h,
          ),
          children: [
            Text(
              heading,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              subheading,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.app.textSecondary,
              ),
            ),
            SizedBox(height: 22.h),

            if (state.currentStep == 0)
              ..._goals.map(
                (g) => OnboardingOptionCard(
                  title: g.title,
                  subtitle: g.sub,
                  icon: g.icon,
                  selected: state.profile.goal == g.title,
                  onTap: () => cubit.selectGoal(g.title),
                ),
              ),

            if (state.currentStep == 1)
              ..._levels.map(
                (l) => OnboardingOptionCard(
                  title: l.title,
                  subtitle: l.sub,
                  icon: l.icon,
                  selected: state.profile.experienceLevel == l.title,
                  onTap: () => cubit.selectExperience(l.title),
                ),
              ),

            if (state.currentStep == 2)
              ...[2, 3, 4, 5, 6].map(
                (days) => OnboardingOptionCard(
                  title: '$days Days / Week',
                  subtitle: days <= 3
                      ? 'Full-body or Upper/Lower split'
                      : 'Push/Pull/Legs or Upper/Lower split',
                  icon: HugeIcons.strokeRoundedCalendar03,
                  selected: state.profile.daysPerWeek == days,
                  onTap: () => cubit.selectDaysPerWeek(days),
                ),
              ),

            if (state.currentStep == 3)
              ...[30, 45, 60, 75, 90].map(
                (mins) => OnboardingOptionCard(
                  title: '$mins Minutes',
                  subtitle: mins <= 30
                      ? 'Focused 4-exercise express session'
                      : mins <= 60
                      ? 'Balanced 5–6 exercise workout'
                      : 'High-volume 6–7 exercise session',
                  icon: HugeIcons.strokeRoundedTimer01,
                  selected: state.profile.sessionMinutes == mins,
                  onTap: () => cubit.selectSessionMinutes(mins),
                ),
              ),

            if (state.currentStep == 4)
              ..._equipmentOptions.map(
                (eq) => OnboardingOptionCard(
                  title: eq.title,
                  subtitle: eq.sub,
                  icon: eq.icon,
                  selected: state.profile.equipmentAccess.contains(eq.title),
                  onTap: () => cubit.toggleEquipment(eq.title),
                ),
              ),

            if (state.currentStep == 5)
              Wrap(
                spacing: 10.w,
                runSpacing: 10.h,
                children: _injuries.map((injury) {
                  final selected = state.profile.injuries.contains(injury);
                  return ChoiceChip(
                    label: Text(injury),
                    selected: selected,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      cubit.toggleInjury(injury);
                    },
                    selectedColor: context.colors.primary.withValues(
                      alpha: 0.16,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? context.colors.primary
                          : context.colors.onSurface,
                    ),
                  );
                }).toList(),
              ),
          ],
        ),

        // Floating Frosted Progress Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: OnboardingProgressHeader(
            currentStep: state.currentStep,
            totalSteps: OnboardingState.totalSteps,
            showBack: state.currentStep > 0,
            onBack: cubit.previousStep,
            onSkip: cubit.skipOnboarding,
          ),
        ),

        // Floating Frosted Bottom CTA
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
                    alpha: isDark ? 0.82 : 0.88,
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
                  child: ElevatedButton(
                    onPressed: state.canProceed
                        ? () {
                            HapticFeedback.mediumImpact();
                            cubit.nextOrGenerate();
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Text(
                      isLast ? 'Generate My Plan' : 'Continue',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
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
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onOfflineFallback;
  final VoidCallback onBack;

  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.onOfflineFallback,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedAlertCircle,
              size: 40.sp,
              color: AppColors.error,
            ),
            SizedBox(height: 14.h),
            Text(
              'Could Not Generate Plan',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.app.textSecondary,
              ),
            ),
            SizedBox(height: 22.h),
            SizedBox(
              width: double.infinity,
              height: 44.h,
              child: ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: const Text('Retry AI Generation'),
              ),
            ),
            SizedBox(height: 10.h),
            SizedBox(
              width: double.infinity,
              height: 44.h,
              child: OutlinedButton(
                onPressed: onOfflineFallback,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: const Text('Build Smart Offline Split'),
              ),
            ),
            SizedBox(height: 8.h),
            TextButton(onPressed: onBack, child: const Text('Back')),
          ],
        ),
      ),
    );
  }
}
