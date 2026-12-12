import 'package:liftup/feature/workout/domain/entities/routine_entity.dart';
import 'package:liftup/feature/workout/domain/entities/routine_folder_entity.dart';
import 'package:liftup/feature/workout/domain/entities/workout_session_entity.dart';

abstract class RoutineRepository {
  Future<List<RoutineEntity>> getRoutineList({bool forceRefresh = false});
  Future<RoutineEntity?> getRoutineDetail(int routineId);
  Future<void> saveRoutine(RoutineEntity routine);
  Future<void> updateRoutine(RoutineEntity routine);
  Future<void> softDeleteRoutine(int routineId);
  Future<void> saveWorkout(WorkoutSessionEntity session);

  // Folders & ordering
  Future<List<RoutineFolderEntity>> getFolders();
  Future<RoutineFolderEntity> createFolder(String name);
  Future<void> renameFolder(int folderId, String newName);
  Future<void> deleteFolder(int folderId);
  Future<void> assignRoutineToFolder(int routineId, int? folderId);
  Future<void> reorderRoutines(List<int> routineIds);
}
