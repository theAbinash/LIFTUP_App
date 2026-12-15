import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/core/utils/weight_converter.dart';
import 'package:sqflite/sqflite.dart';

class UserHealthLocalDataSource {
  final DBHelper dbHelper;

  UserHealthLocalDataSource({required this.dbHelper});

  // ---- Body Weight (stored internally in kg) ----

  Future<int> addBodyWeight({
    required int userId,
    required double weight,
    String inputUnit = 'kg',
    DateTime? recordedAt,
    String? notes,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    final weightKg = WeightConverter.toStorageKg(weight, unit: inputUnit);

    return await db.insert('tb_body_weight', {
      'sync_id': UuidGenerator.v4(),
      'bw_user_id': userId,
      'bw_weight_kg': weightKg,
      'bw_recorded_at': (recordedAt ?? DateTime.now()).toIso8601String(),
      'bw_notes': notes,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<List<Map<String, dynamic>>> getBodyWeights(int userId) async {
    final db = await dbHelper.database;
    return await db.query(
      'tb_body_weight',
      where: 'bw_user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'bw_recorded_at DESC',
    );
  }

  Future<int> softDeleteBodyWeight(int bwId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_body_weight',
      {'deleted_at': now, 'updated_at': now},
      where: 'bw_id = ? AND deleted_at IS NULL',
      whereArgs: [bwId],
    );
  }

  // ---- Body Measurements ----

  Future<int> addBodyMeasurement({
    required int userId,
    required String partName,
    required double value,
    String unit = 'cm',
    DateTime? recordedAt,
    String? notes,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.insert('tb_body_measurement', {
      'sync_id': UuidGenerator.v4(),
      'bm_user_id': userId,
      'bm_part_name': partName,
      'bm_value': value,
      'bm_unit': unit,
      'bm_recorded_at': (recordedAt ?? DateTime.now()).toIso8601String(),
      'bm_notes': notes,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<List<Map<String, dynamic>>> getBodyMeasurements(int userId) async {
    final db = await dbHelper.database;
    return await db.query(
      'tb_body_measurement',
      where: 'bm_user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'bm_recorded_at DESC',
    );
  }

  Future<int> softDeleteBodyMeasurement(int bmId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_body_measurement',
      {'deleted_at': now, 'updated_at': now},
      where: 'bm_id = ? AND deleted_at IS NULL',
      whereArgs: [bmId],
    );
  }

  // ---- User Settings ----

  Future<void> upsertUserSettings({
    required int userId,
    String weightUnit = 'kg',
    String distanceUnit = 'km',
    String themeMode = 'system',
    bool notificationsEnabled = true,
    String language = 'English',
    int defaultRestSeconds = 90,
    int? weeklyGoal,
    int? weekStartDay,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    final existing = await db.query(
      'tb_user_settings',
      columns: ['us_id', 'us_weekly_goal', 'us_week_start_day'],
      where: 'us_user_id = ?',
      whereArgs: [userId],
    );

    if (existing.isEmpty) {
      await db.insert('tb_user_settings', {
        'sync_id': UuidGenerator.v4(),
        'us_user_id': userId,
        'us_weight_unit': weightUnit,
        'us_distance_unit': distanceUnit,
        'us_theme_mode': themeMode,
        'us_notifications_enabled': notificationsEnabled ? 1 : 0,
        'us_language': language,
        'us_default_rest_seconds': defaultRestSeconds,
        'us_weekly_goal': weeklyGoal ?? 4,
        'us_week_start_day': weekStartDay ?? 1,
        'created_at': now,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.update(
        'tb_user_settings',
        {
          'us_weight_unit': weightUnit,
          'us_distance_unit': distanceUnit,
          'us_theme_mode': themeMode,
          'us_notifications_enabled': notificationsEnabled ? 1 : 0,
          'us_language': language,
          'us_default_rest_seconds': defaultRestSeconds,
          if (weeklyGoal != null) 'us_weekly_goal': weeklyGoal,
          if (weekStartDay != null) 'us_week_start_day': weekStartDay,
          'updated_at': now,
          'deleted_at': null,
        },
        where: 'us_user_id = ?',
        whereArgs: [userId],
      );
    }
  }

  Future<Map<String, dynamic>?> getUserSettings(int userId) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'tb_user_settings',
      where: 'us_user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }
}
