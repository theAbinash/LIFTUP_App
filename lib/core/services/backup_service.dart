import 'dart:convert';

import 'package:liftup/core/database/db_helper.dart';
import 'package:liftup/core/utils/uuid_generator.dart';
import 'package:liftup/feature/profile/domain/services/body_tracking_calculator.dart';
import 'package:sqflite/sqflite.dart';

enum CsvDataset {
  workoutSessions,
  workoutSets,
  exerciseHistory,
  bodyWeight,
  bodyMeasurements,
  personalRecords,
}

enum RestoreMode { merge, replace }

class BackupRestoreResult {
  final bool success;
  final String message;
  final int recordsImported;
  final int recordsSkipped;

  const BackupRestoreResult({
    required this.success,
    required this.message,
    this.recordsImported = 0,
    this.recordsSkipped = 0,
  });
}

class BackupService {
  static const int currentBackupSchemaVersion = 1;

  final DBHelper dbHelper;

  BackupService({required this.dbHelper});

  static const List<String> _orderedExportTables = [
    'tb_user_settings',
    'tb_exercise_mtr',
    'tb_exercise_muscle',
    'tb_routine_folder',
    'tb_routine_header',
    'tb_routine_detail',
    'tb_routine_set',
    'tb_workout_session',
    'tb_workout_exercise',
    'tb_workout_set',
    'tb_body_weight',
    'tb_body_measurement',
  ];

  // ---- JSON Export ----

  Future<String> exportJsonBackup({
    bool includeProgressPhotos = false,
  }) async {
    final db = await dbHelper.database;
    final data = <String, List<Map<String, dynamic>>>{};

    for (final table in _orderedExportTables) {
      data[table] = await db.query(table);
    }

    if (includeProgressPhotos) {
      data['tb_progress_photo'] = await db.query('tb_progress_photo');
    }

    final payload = <String, dynamic>{
      'app': 'LiftUp',
      'schema_version': currentBackupSchemaVersion,
      'db_version': DBHelper.databaseVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'includes_progress_photos': includeProgressPhotos,
      'data': data,
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  // ---- CSV Export ----

  String _escapeCsv(Object? value) {
    if (value == null) return '';
    final str = value.toString();
    if (str.contains(',') ||
        str.contains('"') ||
        str.contains('\n') ||
        str.contains('\r')) {
      return '"${str.replaceAll('"', '""')}"';
    }
    return str;
  }

  String _toCsv(List<String> headers, List<List<Object?>> rows) {
    final buf = StringBuffer();
    buf.writeln(headers.map(_escapeCsv).join(','));
    for (final row in rows) {
      buf.writeln(row.map(_escapeCsv).join(','));
    }
    return buf.toString();
  }

  Future<String> exportCsv(CsvDataset dataset, {int userId = 1}) async {
    final db = await dbHelper.database;
    final effectiveUserId = userId <= 0 ? 1 : userId;

    switch (dataset) {
      case CsvDataset.workoutSessions:
        final rows = await db.query(
          'tb_workout_session',
          where: 'ws_user_id = ? AND deleted_at IS NULL',
          whereArgs: [effectiveUserId],
          orderBy: 'ws_start_time DESC',
        );
        return _toCsv(
          [
            'session_id',
            'uuid',
            'routine_name',
            'start_time',
            'end_time',
            'status',
            'duration_ms',
            'notes',
          ],
          rows
              .map(
                (r) => [
                  r['ws_id'],
                  r['sync_id'],
                  r['ws_routine_name'],
                  r['ws_start_time'],
                  r['ws_end_time'],
                  r['ws_status'],
                  r['ws_total_duration'],
                  r['ws_notes'],
                ],
              )
              .toList(),
        );

      case CsvDataset.workoutSets:
        final rows = await db.rawQuery(
          '''
          SELECT
            wset.wset_id,
            wset.sync_id,
            ws.ws_id,
            ws.ws_start_time,
            ws.ws_routine_name,
            COALESCE(ex.exercise_name, 'Exercise') AS exercise_name,
            wset.wset_set,
            wset.wset_actual_weight,
            wset.wset_actual_reps,
            wset.wset_set_type,
            wset.wset_rpe,
            wset.wset_is_completed,
            wset.wset_completed_at
          FROM tb_workout_set wset
          INNER JOIN tb_workout_exercise we ON we.we_id = wset.wset_we_id
          INNER JOIN tb_workout_session ws ON ws.ws_id = we.we_ws_id
          LEFT JOIN tb_exercise_mtr ex ON ex.exercise_id = we.we_exercise_id
          WHERE ws.ws_user_id = ? AND wset.deleted_at IS NULL AND we.deleted_at IS NULL AND ws.deleted_at IS NULL
          ORDER BY ws.ws_start_time DESC, wset.wset_set ASC
          ''',
          [effectiveUserId],
        );
        return _toCsv(
          [
            'set_id',
            'uuid',
            'session_id',
            'session_date',
            'routine_name',
            'exercise_name',
            'set_index',
            'weight_kg',
            'reps',
            'set_type',
            'rpe',
            'is_completed',
            'completed_at',
          ],
          rows
              .map(
                (r) => [
                  r['wset_id'],
                  r['sync_id'],
                  r['ws_id'],
                  r['ws_start_time'],
                  r['ws_routine_name'],
                  r['exercise_name'],
                  r['wset_set'],
                  r['wset_actual_weight'],
                  r['wset_actual_reps'],
                  r['wset_set_type'],
                  r['wset_rpe'],
                  r['wset_is_completed'],
                  r['wset_completed_at'],
                ],
              )
              .toList(),
        );

      case CsvDataset.exerciseHistory:
        final rows = await db.rawQuery(
          '''
          SELECT
            ws.ws_start_time,
            COALESCE(ex.exercise_name, 'Exercise') AS exercise_name,
            wset.wset_set,
            wset.wset_actual_weight,
            wset.wset_actual_reps,
            wset.wset_set_type,
            wset.wset_rpe
          FROM tb_workout_set wset
          INNER JOIN tb_workout_exercise we ON we.we_id = wset.wset_we_id
          INNER JOIN tb_workout_session ws ON ws.ws_id = we.we_ws_id
          LEFT JOIN tb_exercise_mtr ex ON ex.exercise_id = we.we_exercise_id
          WHERE ws.ws_user_id = ? AND ws.ws_status = 1 AND wset.wset_is_completed = 1
            AND wset.deleted_at IS NULL AND we.deleted_at IS NULL AND ws.deleted_at IS NULL
          ORDER BY ws.ws_start_time DESC, ex.exercise_name ASC, wset.wset_set ASC
          ''',
          [effectiveUserId],
        );
        return _toCsv(
          [
            'date',
            'exercise_name',
            'set_index',
            'weight_kg',
            'reps',
            'set_type',
            'rpe',
          ],
          rows
              .map(
                (r) => [
                  r['ws_start_time'],
                  r['exercise_name'],
                  r['wset_set'],
                  r['wset_actual_weight'],
                  r['wset_actual_reps'],
                  r['wset_set_type'],
                  r['wset_rpe'],
                ],
              )
              .toList(),
        );

      case CsvDataset.bodyWeight:
        final rows = await db.query(
          'tb_body_weight',
          where: 'bw_user_id = ? AND deleted_at IS NULL',
          whereArgs: [effectiveUserId],
          orderBy: 'bw_recorded_at DESC',
        );
        return _toCsv(
          ['id', 'uuid', 'weight_kg', 'recorded_at', 'notes'],
          rows
              .map(
                (r) => [
                  r['bw_id'],
                  r['sync_id'],
                  r['bw_weight_kg'],
                  r['bw_recorded_at'],
                  r['bw_notes'],
                ],
              )
              .toList(),
        );

      case CsvDataset.bodyMeasurements:
        final rows = await db.query(
          'tb_body_measurement',
          where: 'bm_user_id = ? AND deleted_at IS NULL',
          whereArgs: [effectiveUserId],
          orderBy: 'bm_recorded_at DESC',
        );
        return _toCsv(
          ['id', 'uuid', 'part_name', 'value_cm', 'unit', 'recorded_at', 'notes'],
          rows
              .map(
                (r) => [
                  r['bm_id'],
                  r['sync_id'],
                  r['bm_part_name'],
                  r['bm_value'],
                  r['bm_unit'],
                  r['bm_recorded_at'],
                  r['bm_notes'],
                ],
              )
              .toList(),
        );

      case CsvDataset.personalRecords:
        final rows = await db.rawQuery(
          '''
          SELECT
            ws.ws_id,
            ws.ws_start_time,
            we.we_exercise_id AS ex_id,
            COALESCE(ex.exercise_name, 'Exercise') AS ex_name,
            COALESCE(ex.exercise_etm_id, 1) AS etm_id,
            COALESCE(wset.wset_actual_weight, 0) AS w,
            COALESCE(wset.wset_actual_reps, 0) AS r
          FROM tb_workout_set wset
          INNER JOIN tb_workout_exercise we ON we.we_id = wset.wset_we_id AND we.deleted_at IS NULL
          INNER JOIN tb_workout_session ws ON ws.ws_id = we.we_ws_id AND ws.ws_user_id = ? AND ws.ws_status = 1 AND ws.deleted_at IS NULL
          LEFT JOIN tb_exercise_mtr ex ON ex.exercise_id = we.we_exercise_id
          WHERE wset.deleted_at IS NULL AND wset.wset_is_completed = 1 AND COALESCE(wset.wset_set_type, 'normal') != 'warmup'
          ORDER BY ws.ws_start_time ASC
          ''',
          [effectiveUserId],
        );
        final sets = rows
            .map((r) {
              final dt = DateTime.tryParse((r['ws_start_time'] as String?) ?? '');
              if (dt == null) return null;
              return (
                sessionId: (r['ws_id'] as num).toInt(),
                startTime: dt,
                exerciseId: (r['ex_id'] as num).toInt(),
                exerciseName: (r['ex_name'] as String?) ?? 'Exercise',
                isRepsOnly: ((r['etm_id'] as num?)?.toInt() ?? 1) == 2,
                weightKg: (r['w'] as num?)?.toDouble() ?? 0.0,
                reps: (r['r'] as num?)?.toInt() ?? 0,
              );
            })
            .whereType<
              ({
                int sessionId,
                DateTime startTime,
                int exerciseId,
                String exerciseName,
                bool isRepsOnly,
                double weightKg,
                int reps,
              })
            >()
            .toList();
        final prs = BodyTrackingCalculator.computePersonalRecords(
          completedWorkingSets: sets,
          weightUnit: 'kg',
        );
        return _toCsv(
          [
            'exercise_id',
            'exercise_name',
            'heaviest_kg',
            'est_1rm_kg',
            'max_reps',
            'latest_weight_kg',
            'latest_reps',
            'best_date',
          ],
          prs.records
              .map(
                (p) => [
                  p.exerciseId,
                  p.exerciseName,
                  p.heaviestWeightKg.toStringAsFixed(1),
                  p.est1RmKg.toStringAsFixed(1),
                  p.maxReps,
                  p.latestWeightKg.toStringAsFixed(1),
                  p.latestReps,
                  p.bestDate?.toIso8601String() ?? '',
                ],
              )
              .toList(),
        );
    }
  }

  // ---- JSON Import & Transactional Restore ----

  Future<BackupRestoreResult> importJsonBackup(
    String jsonContent, {
    required RestoreMode mode,
  }) async {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonContent);
    } catch (_) {
      return const BackupRestoreResult(
        success: false,
        message: 'Invalid backup file: could not parse JSON.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const BackupRestoreResult(
        success: false,
        message: 'Invalid backup format: expected JSON object.',
      );
    }

    final schemaVersion = decoded['schema_version'];
    if (schemaVersion is! int || schemaVersion != currentBackupSchemaVersion) {
      return BackupRestoreResult(
        success: false,
        message:
            'Incompatible backup version ($schemaVersion). Expected version $currentBackupSchemaVersion.',
      );
    }

    final rawData = decoded['data'];
    if (rawData is! Map<String, dynamic>) {
      return const BackupRestoreResult(
        success: false,
        message: 'Invalid backup: missing "data" section.',
      );
    }

    final db = await dbHelper.database;
    int importedCount = 0;
    int skippedCount = 0;

    try {
      await db.transaction((txn) async {
        if (mode == RestoreMode.replace) {
          for (final table in _orderedExportTables.reversed) {
            await txn.delete(table);
          }
        }

        // Track ID remaps when merging so child foreign keys remain intact
        final exMap = <int, int>{};
        final folderMap = <int, int>{};
        final rhMap = <int, int>{};
        final rdMap = <int, int>{};
        final wsMap = <int, int>{};
        final weMap = <int, int>{};

        Future<void> importTable(
          String table, {
          String? pkCol,
          Map<int, int>? idOutMap,
          Map<String, Map<int, int>> fkRemaps = const {},
        }) async {
          final list = rawData[table];
          if (list == null) return;
          if (list is! List) {
            throw FormatException('Invalid table list for $table');
          }

          final existingSyncIds = <String>{};
          if (mode == RestoreMode.merge) {
            final existing = await txn.query(table, columns: ['sync_id']);
            for (final r in existing) {
              final sid = r['sync_id'] as String?;
              if (sid != null && sid.isNotEmpty) existingSyncIds.add(sid);
            }
          }

          for (final item in list) {
            if (item is! Map) {
              throw FormatException('Invalid row object in $table');
            }
            final row = Map<String, dynamic>.from(item);
            final sid = (row['sync_id'] as String?) ?? UuidGenerator.v4();
            row['sync_id'] = sid;

            final oldId = pkCol != null ? (row[pkCol] as num?)?.toInt() : null;

            if (mode == RestoreMode.merge && existingSyncIds.contains(sid)) {
              skippedCount++;
              if (oldId != null && idOutMap != null && pkCol != null) {
                final found = await txn.query(
                  table,
                  columns: [pkCol],
                  where: 'sync_id = ?',
                  whereArgs: [sid],
                  limit: 1,
                );
                if (found.isNotEmpty) {
                  idOutMap[oldId] = (found.first[pkCol] as num).toInt();
                }
              }
              continue;
            }

            // Remap parent FKs if parent was remapped during merge
            for (final fkEntry in fkRemaps.entries) {
              final fkVal = (row[fkEntry.key] as num?)?.toInt();
              if (fkVal != null && fkEntry.value.containsKey(fkVal)) {
                row[fkEntry.key] = fkEntry.value[fkVal];
              }
            }

            if (mode == RestoreMode.merge && pkCol != null) {
              row.remove(pkCol);
            }

            final newId = await txn.insert(
              table,
              row,
              conflictAlgorithm: ConflictAlgorithm.abort,
            );
            importedCount++;
            if (oldId != null && idOutMap != null) {
              idOutMap[oldId] = newId;
            }
          }
        }

        // User settings: upsert by us_user_id in merge mode
        final settingsList = rawData['tb_user_settings'];
        if (settingsList is List) {
          for (final item in settingsList) {
            if (item is! Map) continue;
            final row = Map<String, dynamic>.from(item);
            if (mode == RestoreMode.merge) {
              row.remove('us_id');
              await txn.insert(
                'tb_user_settings',
                row,
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            } else {
              await txn.insert('tb_user_settings', row);
            }
            importedCount++;
          }
        }

        await importTable('tb_exercise_mtr', pkCol: 'exercise_id', idOutMap: exMap);
        await importTable(
          'tb_exercise_muscle',
          pkCol: 'em_id',
          fkRemaps: {'em_exercise_id': exMap},
        );
        await importTable(
          'tb_routine_folder',
          pkCol: 'rf_id',
          idOutMap: folderMap,
        );
        await importTable(
          'tb_routine_header',
          pkCol: 'rh_id',
          idOutMap: rhMap,
          fkRemaps: {'rh_folder_id': folderMap},
        );
        await importTable(
          'tb_routine_detail',
          pkCol: 'rd_id',
          idOutMap: rdMap,
          fkRemaps: {'rd_rh_id': rhMap, 'rd_exercise_id': exMap},
        );
        await importTable(
          'tb_routine_set',
          pkCol: 'rs_id',
          fkRemaps: {'rs_rd_id': rdMap},
        );
        await importTable(
          'tb_workout_session',
          pkCol: 'ws_id',
          idOutMap: wsMap,
          fkRemaps: {'ws_rh_id': rhMap},
        );
        await importTable(
          'tb_workout_exercise',
          pkCol: 'we_id',
          idOutMap: weMap,
          fkRemaps: {'we_ws_id': wsMap, 'we_exercise_id': exMap},
        );
        await importTable(
          'tb_workout_set',
          pkCol: 'wset_id',
          fkRemaps: {'wset_we_id': weMap},
        );
        await importTable('tb_body_weight', pkCol: 'bw_id');
        await importTable('tb_body_measurement', pkCol: 'bm_id');
      });

      return BackupRestoreResult(
        success: true,
        message:
            'Restored $importedCount records${skippedCount > 0 ? ' ($skippedCount duplicates skipped)' : ''}.',
        recordsImported: importedCount,
        recordsSkipped: skippedCount,
      );
    } catch (e) {
      return BackupRestoreResult(
        success: false,
        message: 'Restore failed and was rolled back: $e',
      );
    }
  }
}
