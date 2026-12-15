import 'package:equatable/equatable.dart';
import 'package:liftup/feature/onboarding/domain/entities/generated_workout_plan_entity.dart';
import 'package:liftup/feature/onboarding/domain/entities/onboarding_profile_entity.dart';

enum OnboardingPhase {
  questionnaire,
  generating,
  preview,
  saving,
  saved,
  error,
}

class OnboardingState extends Equatable {
  static const int totalSteps = 6;

  final OnboardingPhase phase;
  final int currentStep; // 0..5
  final OnboardingProfileEntity profile;
  final GeneratedWorkoutPlanEntity? generatedPlan;
  final String? errorMessage;

  const OnboardingState({
    this.phase = OnboardingPhase.questionnaire,
    this.currentStep = 0,
    this.profile = const OnboardingProfileEntity(),
    this.generatedPlan,
    this.errorMessage,
  });

  bool get canProceed {
    switch (currentStep) {
      case 0:
        return profile.goal != null;
      case 1:
        return profile.experienceLevel != null;
      case 2:
        return profile.daysPerWeek >= 2;
      case 3:
        return profile.sessionMinutes >= 20;
      case 4:
        return profile.equipmentAccess.isNotEmpty;
      case 5:
        return true; // Injuries optional ('None' by default)
      default:
        return true;
    }
  }

  OnboardingState copyWith({
    OnboardingPhase? phase,
    int? currentStep,
    OnboardingProfileEntity? profile,
    GeneratedWorkoutPlanEntity? generatedPlan,
    String? errorMessage,
  }) {
    return OnboardingState(
      phase: phase ?? this.phase,
      currentStep: currentStep ?? this.currentStep,
      profile: profile ?? this.profile,
      generatedPlan: generatedPlan ?? this.generatedPlan,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    phase,
    currentStep,
    profile,
    generatedPlan,
    errorMessage,
  ];
}
