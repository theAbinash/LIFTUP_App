import 'package:liftup/core/session/session_manager.dart';
import 'package:liftup/feature/profile/data/datasources/profile_local_data_source.dart';
import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/domain/entities/progress_photo_entry.dart';
import 'package:liftup/feature/profile/domain/entities/training_statistics.dart';
import 'package:liftup/feature/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileLocalDataSource localDataSource;

  ProfileRepositoryImpl({required this.localDataSource});

  @override
  Future<BodyWeightAnalytics> getBodyWeightAnalytics({
    WeightTimeRange range = WeightTimeRange.month,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getBodyWeightAnalytics(
      userId: userId,
      range: range,
    );
  }

  @override
  Future<void> addBodyWeight({
    required double weight,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    await localDataSource.addBodyWeight(
      userId: userId,
      weight: weight,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
  }

  @override
  Future<void> deleteBodyWeight(int bwId) async {
    await localDataSource.deleteBodyWeight(bwId);
  }

  @override
  Future<void> updateGoalWeight({
    required double? goalWeight,
    required String unit,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    await localDataSource.updateGoalWeight(
      userId: userId,
      goalWeight: goalWeight,
      unit: unit,
    );
  }

  @override
  Future<BodyMeasurementAnalytics> getBodyMeasurementAnalytics({
    String selectedPart = 'Waist',
    WeightTimeRange range = WeightTimeRange.month,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getBodyMeasurementAnalytics(
      userId: userId,
      selectedPart: selectedPart,
      range: range,
    );
  }

  @override
  Future<void> addBodyMeasurement({
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    await localDataSource.addBodyMeasurement(
      userId: userId,
      partName: partName,
      value: value,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
  }

  @override
  Future<void> updateBodyMeasurement({
    required int bmId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  }) async {
    await localDataSource.updateBodyMeasurement(
      bmId: bmId,
      partName: partName,
      value: value,
      unit: unit,
      recordedAt: recordedAt,
      notes: notes,
    );
  }

  @override
  Future<void> deleteBodyMeasurement(int bmId) async {
    await localDataSource.deleteBodyMeasurement(bmId);
  }

  @override
  Future<List<ProgressPhotoEntry>> getProgressPhotos() async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getProgressPhotos(userId);
  }

  @override
  Future<void> addProgressPhoto({
    required String category,
    required String sourceFilePath,
    DateTime? takenAt,
    String? notes,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    await localDataSource.addProgressPhoto(
      userId: userId,
      category: category,
      sourceFilePath: sourceFilePath,
      takenAt: takenAt,
      notes: notes,
    );
  }

  @override
  Future<void> replaceProgressPhoto({
    required int ppId,
    required String oldFilePath,
    required String newSourceFilePath,
    DateTime? takenAt,
  }) async {
    await localDataSource.replaceProgressPhoto(
      ppId: ppId,
      oldFilePath: oldFilePath,
      newSourceFilePath: newSourceFilePath,
      takenAt: takenAt,
    );
  }

  @override
  Future<void> deleteProgressPhoto({
    required int ppId,
    required String filePath,
  }) async {
    await localDataSource.deleteProgressPhoto(ppId: ppId, filePath: filePath);
  }

  @override
  Future<TrainingStatistics> getTrainingStatistics({int? year}) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getTrainingStatistics(
      userId: userId,
      year: year,
    );
  }

  @override
  Future<MuscleDistributionAnalytics> getMuscleDistribution({
    MuscleDistributionPeriod period = MuscleDistributionPeriod.thisWeek,
    int weeklyMinTarget = 10,
    int weeklyMaxTarget = 20,
  }) async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getMuscleDistribution(
      userId: userId,
      period: period,
      weeklyMinTarget: weeklyMinTarget,
      weeklyMaxTarget: weeklyMaxTarget,
    );
  }

  @override
  Future<PersonalRecordsOverview> getPersonalRecords() async {
    final userId = (await SessionManager.getUserId()) ?? 1;
    return await localDataSource.getPersonalRecords(userId);
  }
}
