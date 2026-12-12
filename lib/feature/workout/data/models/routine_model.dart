import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';

class RoutineModel extends RoutineEntity {
  const RoutineModel({
    required super.routineId,
    required super.routineName,
    super.routineCreatedPersonId,
    super.createdPersonName,
    super.routineScope,
    super.folderId,
    super.routineOrder = 0,
    super.routineCreatedDate,
    super.workoutList,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'rh_name': routineName,
      'rh_created_person_id': routineCreatedPersonId,
      'rh_scope': routineScope,
      'rh_folder_id': folderId,
      'rh_order': routineOrder,
      'rh_create_date': routineCreatedDate?.toIso8601String(),
    };

    if (routineId != 0) {
      map['rh_id'] = routineId;
    }

    return map;
  }

  factory RoutineModel.fromMap(Map<String, dynamic> map) {
    return RoutineModel(
      routineId: map['rh_id'] ?? 0,
      routineName: map['rh_name'] ?? '',
      routineCreatedPersonId: map['rh_created_person_id'] ?? 0,
      routineScope: map['rh_scope'] ?? 0,
      folderId: map['rh_folder_id'] as int?,
      routineOrder: (map['rh_order'] as int?) ?? 0,
      routineCreatedDate:
          map['rh_create_date'] != null && map['rh_create_date'] != ''
          ? DateTime.parse(map['rh_create_date'])
          : null,
      workoutList: const [],
    );
  }
}
