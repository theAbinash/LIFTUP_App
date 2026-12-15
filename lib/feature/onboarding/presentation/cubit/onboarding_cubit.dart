import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/feature/onboarding/domain/repositories/ai_workout_repository.dart';
import 'package:liftup/feature/onboarding/presentation/cubit/onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  final AiWorkoutRepository repository;

  OnboardingCubit(this.repository) : super(const OnboardingState());

  void selectGoal(String goal) {
    emit(state.copyWith(profile: state.profile.copyWith(goal: goal)));
  }

  void selectExperience(String level) {
    emit(
      state.copyWith(profile: state.profile.copyWith(experienceLevel: level)),
    );
  }

  void selectDaysPerWeek(int days) {
    emit(state.copyWith(profile: state.profile.copyWith(daysPerWeek: days)));
  }

  void selectSessionMinutes(int minutes) {
    emit(
      state.copyWith(profile: state.profile.copyWith(sessionMinutes: minutes)),
    );
  }

  void toggleEquipment(String item) {
    final current = List<String>.from(state.profile.equipmentAccess);
    if (item == 'Full Gym') {
      emit(
        state.copyWith(
          profile: state.profile.copyWith(equipmentAccess: ['Full Gym']),
        ),
      );
      return;
    }
    current.remove('Full Gym');
    if (current.contains(item)) {
      current.remove(item);
    } else {
      current.add(item);
    }
    emit(
      state.copyWith(profile: state.profile.copyWith(equipmentAccess: current)),
    );
  }

  void toggleInjury(String item) {
    final current = List<String>.from(state.profile.injuries);
    if (item == 'None') {
      emit(state.copyWith(profile: state.profile.copyWith(injuries: ['None'])));
      return;
    }
    current.remove('None');
    if (current.contains(item)) {
      current.remove(item);
    } else {
      current.add(item);
    }
    if (current.isEmpty) current.add('None');
    emit(state.copyWith(profile: state.profile.copyWith(injuries: current)));
  }

  void previousStep() {
    if (state.phase == OnboardingPhase.preview ||
        state.phase == OnboardingPhase.error) {
      emit(
        state.copyWith(
          phase: OnboardingPhase.questionnaire,
          errorMessage: null,
        ),
      );
      return;
    }
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1));
    }
  }

  Future<void> nextOrGenerate() async {
    if (state.currentStep < OnboardingState.totalSteps - 1) {
      emit(state.copyWith(currentStep: state.currentStep + 1));
    } else {
      await generatePlan();
    }
  }

  Future<void> generatePlan({bool allowOfflineFallback = false}) async {
    emit(state.copyWith(phase: OnboardingPhase.generating, errorMessage: null));
    try {
      final plan = await repository.generatePlan(
        state.profile,
        allowOfflineFallback: allowOfflineFallback,
      );
      emit(state.copyWith(phase: OnboardingPhase.preview, generatedPlan: plan));
    } catch (e) {
      emit(
        state.copyWith(
          phase: OnboardingPhase.error,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> saveAndFinish() async {
    final plan = state.generatedPlan;
    if (plan == null) return;
    emit(state.copyWith(phase: OnboardingPhase.saving));
    try {
      await repository.saveGeneratedPlan(plan);
      await SessionManager.setOnboardingCompleted(true);
      emit(state.copyWith(phase: OnboardingPhase.saved));
    } catch (e) {
      emit(
        state.copyWith(
          phase: OnboardingPhase.error,
          errorMessage: 'Could not save plan: $e',
        ),
      );
    }
  }

  Future<void> skipOnboarding() async {
    await SessionManager.setOnboardingCompleted(true);
    emit(state.copyWith(phase: OnboardingPhase.saved));
  }
}
