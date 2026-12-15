import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/repositories/profile_repository.dart';
import 'package:liftup/feature/profile/presentation/bloc/profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository repository;
  WeightTimeRange _currentRange = WeightTimeRange.month;
  WeightTimeRange _measurementRange = WeightTimeRange.month;
  String _selectedMeasurementPart = 'Waist';
  int _selectedTrainingYear = DateTime.now().year;
  MuscleDistributionPeriod _musclePeriod = MuscleDistributionPeriod.thisWeek;
  int _weeklyMinTarget = 10;
  int _weeklyMaxTarget = 20;

  ProfileCubit(this.repository) : super(ProfileInitial());

  Future<void> loadProfile({
    WeightTimeRange? range,
    WeightTimeRange? measurementRange,
    String? selectedPart,
    int? trainingYear,
    MuscleDistributionPeriod? musclePeriod,
    int? weeklyMinTarget,
    int? weeklyMaxTarget,
  }) async {
    if (range != null) _currentRange = range;
    if (measurementRange != null) _measurementRange = measurementRange;
    if (selectedPart != null) _selectedMeasurementPart = selectedPart;
    if (trainingYear != null) _selectedTrainingYear = trainingYear;
    if (musclePeriod != null) _musclePeriod = musclePeriod;
    if (weeklyMinTarget != null) _weeklyMinTarget = weeklyMinTarget;
    if (weeklyMaxTarget != null) _weeklyMaxTarget = weeklyMaxTarget;

    if (state is! ProfileLoaded) {
      emit(ProfileLoading());
    }
    try {
      final results = await Future.wait<dynamic>([
        repository.getBodyWeightAnalytics(range: _currentRange),
        repository.getBodyMeasurementAnalytics(
          selectedPart: _selectedMeasurementPart,
          range: _measurementRange,
        ),
        repository.getProgressPhotos(),
        repository.getTrainingStatistics(year: _selectedTrainingYear),
        repository.getMuscleDistribution(
          period: _musclePeriod,
          weeklyMinTarget: _weeklyMinTarget,
          weeklyMaxTarget: _weeklyMaxTarget,
        ),
        repository.getPersonalRecords(),
      ]);
      emit(
        ProfileLoaded(
          bodyWeight: results[0],
          measurements: results[1],
          progressPhotos: results[2],
          trainingStats: results[3],
          muscleDistribution: results[4],
          personalRecords: results[5],
        ),
      );
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> changeMusclePeriod(MuscleDistributionPeriod period) async {
    await loadProfile(musclePeriod: period);
  }

  Future<void> updateVolumeGuidanceRange(int minTarget, int maxTarget) async {
    await loadProfile(
      weeklyMinTarget: minTarget,
      weeklyMaxTarget: maxTarget,
    );
  }

  Future<void> changeTrainingYear(int year) async {
    await loadProfile(trainingYear: year);
  }

  Future<void> changeWeightRange(WeightTimeRange range) async {
    await loadProfile(range: range);
  }

  Future<void> selectMeasurementPart(String partName) async {
    await loadProfile(selectedPart: partName);
  }

  Future<void> changeMeasurementRange(WeightTimeRange range) async {
    await loadProfile(measurementRange: range);
  }

  Future<void> addBodyWeight({
    required double weight,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    await repository.addBodyWeight(
      weight: weight,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
    await loadProfile();
  }

  Future<void> deleteBodyWeight(int bwId) async {
    await repository.deleteBodyWeight(bwId);
    await loadProfile();
  }

  Future<void> updateGoalWeight({
    required double? goalWeight,
    required String unit,
  }) async {
    await repository.updateGoalWeight(goalWeight: goalWeight, unit: unit);
    await loadProfile();
  }

  Future<void> addBodyMeasurement({
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    await repository.addBodyMeasurement(
      partName: partName,
      value: value,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
    await loadProfile(selectedPart: partName);
  }

  Future<void> updateBodyMeasurement({
    required int bmId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    await repository.updateBodyMeasurement(
      bmId: bmId,
      partName: partName,
      value: value,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
    await loadProfile(selectedPart: partName);
  }

  Future<void> deleteBodyMeasurement(int bmId) async {
    await repository.deleteBodyMeasurement(bmId);
    await loadProfile();
  }

  Future<void> addProgressPhoto({
    required String category,
    required String sourceFilePath,
    DateTime? takenAt,
    String? notes,
  }) async {
    await repository.addProgressPhoto(
      category: category,
      sourceFilePath: sourceFilePath,
      takenAt: takenAt,
      notes: notes,
    );
    await loadProfile();
  }

  Future<void> replaceProgressPhoto({
    required int ppId,
    required String oldFilePath,
    required String newSourceFilePath,
    DateTime? takenAt,
  }) async {
    await repository.replaceProgressPhoto(
      ppId: ppId,
      oldFilePath: oldFilePath,
      newSourceFilePath: newSourceFilePath,
      takenAt: takenAt,
    );
    await loadProfile();
  }

  Future<void> deleteProgressPhoto({
    required int ppId,
    required String filePath,
  }) async {
    await repository.deleteProgressPhoto(ppId: ppId, filePath: filePath);
    await loadProfile();
  }
}
