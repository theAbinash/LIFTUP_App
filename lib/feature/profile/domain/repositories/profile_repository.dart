import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/domain/entities/progress_photo_entry.dart';
import 'package:liftup/feature/profile/domain/entities/training_statistics.dart';

abstract class ProfileRepository {
  Future<BodyWeightAnalytics> getBodyWeightAnalytics({
    WeightTimeRange range = WeightTimeRange.month,
  });

  Future<void> addBodyWeight({
    required double weight,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  });

  Future<void> deleteBodyWeight(int bwId);

  Future<void> updateGoalWeight({
    required double? goalWeight,
    required String unit,
  });

  Future<BodyMeasurementAnalytics> getBodyMeasurementAnalytics({
    String selectedPart = 'Waist',
    WeightTimeRange range = WeightTimeRange.month,
  });

  Future<void> addBodyMeasurement({
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  });

  Future<void> updateBodyMeasurement({
    required int bmId,
    required String partName,
    required double value,
    required String unit,
    DateTime? recordedAt,
    String? notes,
  });

  Future<void> deleteBodyMeasurement(int bmId);

  Future<List<ProgressPhotoEntry>> getProgressPhotos();

  Future<void> addProgressPhoto({
    required String category,
    required String sourceFilePath,
    DateTime? takenAt,
    String? notes,
  });

  Future<void> replaceProgressPhoto({
    required int ppId,
    required String oldFilePath,
    required String newSourceFilePath,
    DateTime? takenAt,
  });

  Future<void> deleteProgressPhoto({
    required int ppId,
    required String filePath,
  });

  Future<TrainingStatistics> getTrainingStatistics({int? year});

  Future<MuscleDistributionAnalytics> getMuscleDistribution({
    MuscleDistributionPeriod period = MuscleDistributionPeriod.thisWeek,
    int weeklyMinTarget = 10,
    int weeklyMaxTarget = 20,
  });

  Future<PersonalRecordsOverview> getPersonalRecords();
}
