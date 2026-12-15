import 'package:liftup/feature/onboarding/domain/entities/generated_workout_plan_entity.dart';
import 'package:liftup/feature/onboarding/domain/entities/onboarding_profile_entity.dart';

abstract class AiWorkoutRepository {
  bool get hasApiKey;
  Future<GeneratedWorkoutPlanEntity> generatePlan(
    OnboardingProfileEntity profile, {
    bool allowOfflineFallback = false,
  });
  Future<void> saveGeneratedPlan(GeneratedWorkoutPlanEntity plan);
}
