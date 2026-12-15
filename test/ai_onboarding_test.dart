import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:liftup/feature/onboarding/data/services/ai_workout_service.dart';
import 'package:liftup/feature/onboarding/domain/entities/generated_workout_plan_entity.dart';
import 'package:liftup/feature/onboarding/domain/entities/onboarding_profile_entity.dart';
import 'package:liftup/feature/onboarding/domain/repositories/ai_workout_repository.dart';
import 'package:liftup/feature/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

class _FakeAiRepo implements AiWorkoutRepository {
  @override
  bool get hasApiKey => false;

  @override
  Future<GeneratedWorkoutPlanEntity> generatePlan(
    OnboardingProfileEntity profile, {
    bool allowOfflineFallback = false,
  }) async {
    return const GeneratedWorkoutPlanEntity(
      programName: 'Test Split',
      summary: 'Test Summary',
      days: [],
    );
  }

  @override
  Future<void> saveGeneratedPlan(GeneratedWorkoutPlanEntity plan) async {}
}

void main() {
  final catalog = [
    const ExerciseEntity(
      exerciseId: 1,
      exerciseName: 'Barbell Bench Press',
      exerciseImageUrl: '',
      exerciseEquipments: ['Barbell'],
      exerciseBodyParts: ['Chest'],
      exerciseType: 2,
    ),
    const ExerciseEntity(
      exerciseId: 2,
      exerciseName: 'Barbell Squat',
      exerciseImageUrl: '',
      exerciseEquipments: ['Barbell'],
      exerciseBodyParts: ['Legs'],
      exerciseType: 2,
    ),
    const ExerciseEntity(
      exerciseId: 3,
      exerciseName: 'Pull Up',
      exerciseImageUrl: '',
      exerciseEquipments: ['Body Weight'],
      exerciseBodyParts: ['Back'],
      exerciseType: 1,
    ),
  ];

  test('AiWorkoutService.mapPlanFromJson strictly maps valid catalog IDs only', () {
    final service = AiWorkoutService(client: http.Client());
    final catalogById = {for (final e in catalog) e.exerciseId: e};

    final plan = service.mapPlanFromJson({
      'program_name': 'Hypertrophy 3-Day',
      'summary': 'Balanced split',
      'days': [
        {
          'day_title': 'Day 1 • Push',
          'focus': 'Chest',
          'exercises': [
            {
              'exercise_id': 1,
              'sets': 4,
              'reps': 8,
              'rest_seconds': 90,
              'notes': 'Control eccentric',
            },
            {
              'exercise_id': 9999, // Invalid ID must be dropped
              'sets': 3,
              'reps': 12,
              'rest_seconds': 60,
            },
          ],
        },
      ],
    }, catalogById);

    expect(plan.programName, 'Hypertrophy 3-Day');
    expect(plan.days.length, 1);
    expect(plan.days.first.exercises.length, 1);
    expect(plan.days.first.exercises.first.exercise.exerciseName, 'Barbell Bench Press');
    expect(plan.days.first.exercises.first.sets, 4);
  });

  test('AiWorkoutService.buildOfflineFallbackPlan builds requested day count from catalog', () {
    final service = AiWorkoutService(client: http.Client());
    final profile = const OnboardingProfileEntity(
      goal: 'Increase Strength',
      experienceLevel: 'Intermediate',
      daysPerWeek: 3,
      sessionMinutes: 45,
      equipmentAccess: ['Full Gym'],
    );

    final plan = service.buildOfflineFallbackPlan(
      profile: profile,
      catalog: catalog,
    );

    expect(plan.days.length, 3);
    expect(plan.days.first.exercises, isNotEmpty);
  });

  test('OnboardingCubit manages steps, multi-select equipment, and injuries', () async {
    final cubit = OnboardingCubit(_FakeAiRepo());

    expect(cubit.state.currentStep, 0);
    expect(cubit.state.canProceed, isFalse);

    cubit.selectGoal('Build Muscle');
    expect(cubit.state.canProceed, isTrue);

    await cubit.nextOrGenerate();
    expect(cubit.state.currentStep, 1);

    cubit.toggleEquipment('Dumbbells Only');
    cubit.toggleEquipment('Bodyweight');
    expect(cubit.state.profile.equipmentAccess, ['Dumbbells Only', 'Bodyweight']);

    cubit.toggleEquipment('Full Gym');
    expect(cubit.state.profile.equipmentAccess, ['Full Gym']);

    cubit.toggleInjury('Knees');
    expect(cubit.state.profile.injuries, ['Knees']);
    cubit.toggleInjury('None');
    expect(cubit.state.profile.injuries, ['None']);

    await cubit.close();
  });
}
