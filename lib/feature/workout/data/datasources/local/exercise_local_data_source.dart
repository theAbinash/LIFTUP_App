import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/workout/data/models/exercise_model.dart';
import 'package:sqflite/sqflite.dart';

abstract class ExerciseLocalDataSource {
  Future<void> saveExerciseList(List<ExerciseModel> dataList);
  Future<List<ExerciseModel>> getExerciseList();
  Future<void> clearExercises();
  Future<ExerciseModel> createCustomExercise({
    required String name,
    required List<String> equipments,
    required List<String> primaryMuscles,
    List<String> secondaryMuscles = const [],
    required int trackingType,
    String? instructions,
  });
  Future<void> updateCustomExercise(ExerciseModel exercise);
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

      final muscleBatch = txn.batch();
      for (final data in dataList) {
        muscleBatch.delete(
          'tb_exercise_muscle',
          where: 'em_exercise_id = ?',
          whereArgs: [data.exerciseId],
        );
        for (final muscle in data.exerciseBodyParts) {
          final name = muscle.trim();
          if (name.isEmpty) continue;
          muscleBatch.insert('tb_exercise_muscle', {
            'sync_id': UuidGenerator.v4(),
            'em_exercise_id': data.exerciseId,
            'em_muscle_name': name,
            'em_is_primary': 1,
            'created_at': now,
            'updated_at': now,
          });
        }
      }
      await muscleBatch.commit(noResult: true);
    });
  }

  @override
  Future<List<ExerciseModel>> getExerciseList() async {
    final db = await dbHelper.database;
    final result = await db.query(
      'tb_exercise_mtr',
      where: 'deleted_at IS NULL',
      orderBy: 'exercise_is_custom DESC, exercise_name ASC',
    );
    return result.map((e) => ExerciseModel.fromMap(e)).toList();
  }

  @override
  Future<void> clearExercises() async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    // Preserve user-created custom exercises when refreshing default library
    await db.update('tb_exercise_mtr', {
      'deleted_at': now,
      'updated_at': now,
    }, where: 'exercise_is_custom = 0');
  }

  @override
  Future<ExerciseModel> createCustomExercise({
    required String name,
    required List<String> equipments,
    required List<String> primaryMuscles,
    List<String> secondaryMuscles = const [],
    required int trackingType,
    String? instructions,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    return await db.transaction((txn) async {
      // Allocate custom ID >= 100000 so remote library IDs never collide
      final maxRow = await txn.rawQuery(
        'SELECT COALESCE(MAX(exercise_id), 100000) AS max_id FROM tb_exercise_mtr',
      );
      final maxId = (maxRow.first['max_id'] as int?) ?? 100000;
      final customId = maxId < 100000 ? 100001 : maxId + 1;

      final model = ExerciseModel(
        exerciseId: customId,
        exerciseName: name.trim(),
        exerciseImageUrl: '',
        exerciseEquipments: equipments,
        exerciseBodyParts: primaryMuscles,
        exerciseType: trackingType,
        exerciseInstructions: instructions?.trim(),
        isCustom: true,
      );

      await txn.insert('tb_exercise_mtr', {
        ...model.toMap(),
        'sync_id': UuidGenerator.v4(),
        'exercise_other_muscle': secondaryMuscles.isNotEmpty
            ? '["${secondaryMuscles.join('","')}"]'
            : null,
        'created_at': now,
        'updated_at': now,
      });

      for (final muscle in primaryMuscles) {
        final m = muscle.trim();
        if (m.isEmpty) continue;
        await txn.insert('tb_exercise_muscle', {
          'sync_id': UuidGenerator.v4(),
          'em_exercise_id': customId,
          'em_muscle_name': m,
          'em_is_primary': 1,
          'created_at': now,
          'updated_at': now,
        });
      }
      for (final muscle in secondaryMuscles) {
        final m = muscle.trim();
        if (m.isEmpty) continue;
        await txn.insert('tb_exercise_muscle', {
          'sync_id': UuidGenerator.v4(),
          'em_exercise_id': customId,
          'em_muscle_name': m,
          'em_is_primary': 0,
          'created_at': now,
          'updated_at': now,
        });
      }

      return model;
    });
  }

  @override
  Future<void> updateCustomExercise(ExerciseModel exercise) async {
    if (!exercise.isCustom) {
      throw StateError('Default library exercises cannot be modified.');
    }
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        'tb_exercise_mtr',
        {...exercise.toMap(), 'updated_at': now},
        where:
            'exercise_id = ? AND exercise_is_custom = 1 AND deleted_at IS NULL',
        whereArgs: [exercise.exerciseId],
      );

      await txn.delete(
        'tb_exercise_muscle',
        where: 'em_exercise_id = ?',
        whereArgs: [exercise.exerciseId],
      );
      for (final muscle in exercise.exerciseBodyParts) {
        final m = muscle.trim();
        if (m.isEmpty) continue;
        await txn.insert('tb_exercise_muscle', {
          'sync_id': UuidGenerator.v4(),
          'em_exercise_id': exercise.exerciseId,
          'em_muscle_name': m,
          'em_is_primary': 1,
          'created_at': now,
          'updated_at': now,
        });
      }
    });
  }
}
