import 'package:liftup/feature/profile/domain/entities/body_weight_entry.dart';

const List<String> kBodyMeasurementParts = [
  'Waist',
  'Chest',
  'Left Arm',
  'Right Arm',
  'Left Thigh',
  'Right Thigh',
  'Hips',
  'Neck',
  'Calves',
];

class BodyMeasurementEntry {
  final int id;
  final String? syncId;
  final String partName;
  final double valueCm;
  final DateTime recordedAt;
  final String? notes;

  const BodyMeasurementEntry({
    required this.id,
    this.syncId,
    required this.partName,
    required this.valueCm,
    required this.recordedAt,
    this.notes,
  });
}

class BodyMeasurementSummary {
  final String partName;
  final double? latestCm;
  final double? previousCm;
  final DateTime? latestRecordedAt;

  const BodyMeasurementSummary({
    required this.partName,
    this.latestCm,
    this.previousCm,
    this.latestRecordedAt,
  });

  double? get changeCm =>
      (latestCm != null && previousCm != null) ? latestCm! - previousCm! : null;
}

class BodyMeasurementChartPoint {
  final DateTime date;
  final double valueCm;

  const BodyMeasurementChartPoint({
    required this.date,
    required this.valueCm,
  });
}

class BodyMeasurementAnalytics {
  final String selectedPart;
  final Map<String, BodyMeasurementSummary> summariesByPart;
  final List<BodyMeasurementEntry> entriesDescForPart;
  final List<BodyMeasurementChartPoint> chartPointsForPart;
  final double? changeInRangeCm;
  final String measurementUnit;
  final WeightTimeRange range;

  const BodyMeasurementAnalytics({
    this.selectedPart = 'Waist',
    this.summariesByPart = const {},
    this.entriesDescForPart = const [],
    this.chartPointsForPart = const [],
    this.changeInRangeCm,
    this.measurementUnit = 'cm',
    this.range = WeightTimeRange.month,
  });

  int get trackedPartsCount =>
      summariesByPart.values.where((s) => s.latestCm != null).length;
}
