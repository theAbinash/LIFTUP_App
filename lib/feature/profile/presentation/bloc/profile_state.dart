import 'package:equatable/equatable.dart';
import 'package:liftup/feature/profile/domain/entities/body_measurement_entry.dart';
import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';
import 'package:liftup/feature/profile/domain/entities/muscle_distribution.dart';
import 'package:liftup/feature/profile/domain/entities/personal_record_summary.dart';
import 'package:liftup/feature/profile/domain/entities/progress_photo_entry.dart';
import 'package:liftup/feature/profile/domain/entities/training_statistics.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileLoaded extends ProfileState {
  final BodyWeightAnalytics bodyWeight;
  final BodyMeasurementAnalytics measurements;
  final List<ProgressPhotoEntry> progressPhotos;
  final TrainingStatistics trainingStats;
  final MuscleDistributionAnalytics muscleDistribution;
  final PersonalRecordsOverview personalRecords;

  const ProfileLoaded({
    required this.bodyWeight,
    this.measurements = const BodyMeasurementAnalytics(),
    this.progressPhotos = const [],
    this.trainingStats = const TrainingStatistics(selectedYear: 2026),
    this.muscleDistribution = const MuscleDistributionAnalytics(),
    this.personalRecords = const PersonalRecordsOverview(),
  });

  @override
  List<Object?> get props => [
    bodyWeight,
    measurements,
    progressPhotos,
    trainingStats,
    muscleDistribution,
    personalRecords,
  ];
}

class ProfileError extends ProfileState {
  final String message;

  const ProfileError(this.message);

  @override
  List<Object?> get props => [message];
}
