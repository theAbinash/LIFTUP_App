import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/workout/data/models/exercise_model.dart';
import 'package:sqflite/sqflite.dart';

abstract class ExerciseLocalDataSource {
  Future<void> saveExerciseList(List<ExerciseModel> dataList);
  Future<List<ExerciseModel>> getExerciseList();
  Future<void> clearExercises();
}

class ExerciseLocalDataSourceImpl implements ExerciseLocalDataSource {
  final DBHelper dbHelper;

  ExerciseLocalDataSourceImpl({required this.dbHelper});

  @override
  Future<void> saveExerciseList(List<ExerciseModel> dataList) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final data in dataList) {
        batch.insert('tb_exercise_mtr', {
          ...data.toMap(),
          'sync_id': UuidGenerator.v4(),
          'created_at': now,
          'updated_at': now,
          'deleted_at': null,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);

      // Keep normalized tb_exercise_muscle table synchronized
      for (final data in dataList) {
        await txn.delete(
          'tb_exercise_muscle',
          where: 'em_exercise_id = ?',
          whereArgs: [data.exerciseId],
        );
        for (final muscle in data.exerciseBodyParts) {
          final name = muscle.trim();
          if (name.isEmpty) continue;
          await txn.insert('tb_exercise_muscle', {
            'sync_id': UuidGenerator.v4(),
            'em_exercise_id': data.exerciseId,
            'em_muscle_name': name,
            'em_is_primary': 1,
            'created_at': now,
            'updated_at': now,
          });
        }
      }
    });
  }

  @override
  Future<List<ExerciseModel>> getExerciseList() async {
    final db = await dbHelper.database;
    final result = await db.query(
      'tb_exercise_mtr',
      where: 'deleted_at IS NULL',
    );
    return result.map((e) => ExerciseModel.fromMap(e)).toList();
  }

  @override
  Future<void> clearExercises() async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.update('tb_exercise_mtr', {'deleted_at': now, 'updated_at': now});
  }
}
