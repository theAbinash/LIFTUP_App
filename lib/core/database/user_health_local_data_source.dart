import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/measurement_converter.dart';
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
    final canonicalCm = MeasurementConverter.toCanonicalCm(value, unit: unit);
    return await db.insert('tb_body_measurement', {
      'sync_id': UuidGenerator.v4(),
      'bm_user_id': userId,
      'bm_part_name': partName,
      'bm_value': canonicalCm,
      'bm_unit': 'cm',
      'bm_recorded_at': (recordedAt ?? DateTime.now()).toIso8601String(),
      'bm_notes': notes,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<int> updateBodyMeasurement({
    required int bmId,
    required String partName,
    required double value,
    String unit = 'cm',
    DateTime? recordedAt,
    String? notes,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    final canonicalCm = MeasurementConverter.toCanonicalCm(value, unit: unit);
    return await db.update(
      'tb_body_measurement',
      {
        'bm_part_name': partName,
        'bm_value': canonicalCm,
        'bm_unit': 'cm',
        if (recordedAt != null) 'bm_recorded_at': recordedAt.toIso8601String(),
        'bm_notes': notes,
        'updated_at': now,
      },
      where: 'bm_id = ? AND deleted_at IS NULL',
      whereArgs: [bmId],
    );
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
    String? measurementUnit,
    String distanceUnit = 'km',
    String themeMode = 'system',
    bool notificationsEnabled = true,
    String language = 'English',
    int defaultRestSeconds = 90,
    int? weeklyGoal,
    int? weekStartDay,
    double? goalWeightKg,
    bool clearGoalWeight = false,
    bool? workoutReminderEnabled,
    String? workoutReminderDays,
    String? workoutReminderTime,
    bool? weightReminderEnabled,
    String? weightReminderDays,
    String? weightReminderTime,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    final existing = await db.query(
      'tb_user_settings',
      columns: [
        'us_id',
        'us_weekly_goal',
        'us_week_start_day',
        'us_goal_weight_kg',
      ],
      where: 'us_user_id = ?',
      whereArgs: [userId],
    );

    if (existing.isEmpty) {
      await db.insert('tb_user_settings', {
        'sync_id': UuidGenerator.v4(),
        'us_user_id': userId,
        'us_weight_unit': weightUnit,
        'us_measurement_unit': measurementUnit ?? 'cm',
        'us_distance_unit': distanceUnit,
        'us_theme_mode': themeMode,
        'us_notifications_enabled': notificationsEnabled ? 1 : 0,
        'us_language': language,
        'us_default_rest_seconds': defaultRestSeconds,
        'us_weekly_goal': weeklyGoal ?? 4,
        'us_week_start_day': weekStartDay ?? 1,
        'us_goal_weight_kg': clearGoalWeight ? null : goalWeightKg,
        'us_workout_reminder_enabled':
            (workoutReminderEnabled ?? false) ? 1 : 0,
        'us_workout_reminder_days': workoutReminderDays ?? '1,3,5',
        'us_workout_reminder_time': workoutReminderTime ?? '18:00',
        'us_weight_reminder_enabled': (weightReminderEnabled ?? false) ? 1 : 0,
        'us_weight_reminder_days': weightReminderDays ?? '1,2,3,4,5,6,7',
        'us_weight_reminder_time': weightReminderTime ?? '08:00',
        'created_at': now,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.update(
        'tb_user_settings',
        {
          'us_weight_unit': weightUnit,
          if (measurementUnit != null) 'us_measurement_unit': measurementUnit,
          'us_distance_unit': distanceUnit,
          'us_theme_mode': themeMode,
          'us_notifications_enabled': notificationsEnabled ? 1 : 0,
          'us_language': language,
          'us_default_rest_seconds': defaultRestSeconds,
          if (weeklyGoal != null) 'us_weekly_goal': weeklyGoal,
          if (weekStartDay != null) 'us_week_start_day': weekStartDay,
          if (clearGoalWeight)
            'us_goal_weight_kg': null
          else if (goalWeightKg != null)
            'us_goal_weight_kg': goalWeightKg,
          if (workoutReminderEnabled != null)
            'us_workout_reminder_enabled': workoutReminderEnabled ? 1 : 0,
          if (workoutReminderDays != null)
            'us_workout_reminder_days': workoutReminderDays,
          if (workoutReminderTime != null)
            'us_workout_reminder_time': workoutReminderTime,
          if (weightReminderEnabled != null)
            'us_weight_reminder_enabled': weightReminderEnabled ? 1 : 0,
          if (weightReminderDays != null)
            'us_weight_reminder_days': weightReminderDays,
          if (weightReminderTime != null)
            'us_weight_reminder_time': weightReminderTime,
          'updated_at': now,
          'deleted_at': null,
        },
        where: 'us_user_id = ?',
        whereArgs: [userId],
      );
    }
  }

  Future<void> updateGoalWeight({
    required int userId,
    required double? goalWeight,
    String inputUnit = 'kg',
  }) async {
    final existing = await getUserSettings(userId);
    final goalKg = goalWeight == null
        ? null
        : WeightConverter.toStorageKg(goalWeight, unit: inputUnit);
    await upsertUserSettings(
      userId: userId,
      weightUnit: (existing?['us_weight_unit'] as String?) ?? 'kg',
      measurementUnit: (existing?['us_measurement_unit'] as String?) ?? 'cm',
      distanceUnit: (existing?['us_distance_unit'] as String?) ?? 'km',
      themeMode: (existing?['us_theme_mode'] as String?) ?? 'system',
      notificationsEnabled:
          ((existing?['us_notifications_enabled'] as int?) ?? 1) == 1,
      language: (existing?['us_language'] as String?) ?? 'English',
      defaultRestSeconds:
          (existing?['us_default_rest_seconds'] as int?) ?? 90,
      weeklyGoal: (existing?['us_weekly_goal'] as int?) ?? 4,
      weekStartDay: (existing?['us_week_start_day'] as int?) ?? 1,
      goalWeightKg: goalKg,
      clearGoalWeight: goalKg == null,
    );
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

  // ---- Private Progress Photos (local file metadata only) ----

  Future<int> addProgressPhoto({
    required int userId,
    required String category,
    required String filePath,
    DateTime? takenAt,
    String? notes,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.insert('tb_progress_photo', {
      'sync_id': UuidGenerator.v4(),
      'pp_user_id': userId,
      'pp_category': category,
      'pp_file_path': filePath,
      'pp_taken_at': (takenAt ?? DateTime.now()).toIso8601String(),
      'pp_notes': notes,
      'pp_is_private': 1,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<List<Map<String, dynamic>>> getProgressPhotos(int userId) async {
    final db = await dbHelper.database;
    return await db.query(
      'tb_progress_photo',
      where: 'pp_user_id = ? AND deleted_at IS NULL',
      whereArgs: [userId],
      orderBy: 'pp_taken_at DESC, pp_id DESC',
    );
  }

  Future<int> replaceProgressPhoto({
    required int ppId,
    required String newFilePath,
    DateTime? takenAt,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_progress_photo',
      {
        'pp_file_path': newFilePath,
        if (takenAt != null) 'pp_taken_at': takenAt.toIso8601String(),
        'updated_at': now,
      },
      where: 'pp_id = ? AND deleted_at IS NULL',
      whereArgs: [ppId],
    );
  }

  Future<int> softDeleteProgressPhoto(int ppId) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'tb_progress_photo',
      {'deleted_at': now, 'updated_at': now},
      where: 'pp_id = ? AND deleted_at IS NULL',
      whereArgs: [ppId],
    );
  }
}
