import 'dart:convert';

import 'package:liftup/feature/workout/domain/entities/exercise_entity.dart';

class ExerciseModel extends ExerciseEntity {
  const ExerciseModel({
    required super.exerciseId,
    required super.exerciseName,
    required super.exerciseImageUrl,
    required super.exerciseEquipments,
    required super.exerciseBodyParts,
    required super.exerciseType,
    super.exerciseMeasurementFlag,
    super.exerciseInstructions,
    super.isCustom = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'exercise_id': exerciseId,
      'exercise_name': exerciseName,
      'exercise_image_url': exerciseImageUrl,
      'exercise_equipments': jsonEncode(exerciseEquipments),
      'exercise_primary_muscle': jsonEncode(exerciseBodyParts),
      'exercise_measurement_flag': exerciseMeasurementFlag,
      'exercise_etm_id': exerciseType,
      'exercise_instructions': exerciseInstructions,
      'exercise_is_custom': isCustom ? 1 : 0,
    };
  }

  factory ExerciseModel.fromMap(Map<String, dynamic> map) {
    return ExerciseModel(
      exerciseId: map['exercise_id'] ?? 0,
      exerciseName: map['exercise_name'] ?? '',
      exerciseImageUrl: map['exercise_image_url'] ?? '',
      exerciseEquipments: map['exercise_equipments'] != null
          ? List<String>.from(jsonDecode(map['exercise_equipments']))
          : [],
      exerciseBodyParts: map['exercise_primary_muscle'] != null
          ? List<String>.from(jsonDecode(map['exercise_primary_muscle']))
          : [],
      exerciseMeasurementFlag: map['exercise_measurement_flag'] ?? 0,
      exerciseType: map['exercise_etm_id'] ?? 0,
      exerciseInstructions: map['exercise_instructions'] as String?,
      isCustom: (map['exercise_is_custom'] as int? ?? 0) == 1,
    );
  }

  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      exerciseId: json['exercise_id'] ?? 0,
      exerciseName: json['exercise_name'] ?? 'Unknown',
      exerciseImageUrl: json['exercise_image_url'] ?? '',
      exerciseEquipments:
          (json['exercise_equipments'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      exerciseBodyParts:
          (json['exercise_primary_muscle'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      exerciseMeasurementFlag: json['exercise_measurement_flag'] ?? 0,
      exerciseType: json['exercise_etm_id'] ?? 0,
      exerciseInstructions: json['exercise_instructions'] as String?,
      isCustom: (json['exercise_is_custom'] as int? ?? 0) == 1,
    );
  }
}
