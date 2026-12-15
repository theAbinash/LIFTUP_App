import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  static Database? _database;
  static const int databaseVersion = 1;

  DBHelper._internal();
  factory DBHelper() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB("liftup_app.db");
    return _database!;
  }

  @visibleForTesting
  static void setTestDatabase(Database? db) {
    _database = db;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: databaseVersion,
      onCreate: createTables,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
        await _ensureUserSettingsColumns(db);
      },
    );
  }

  static Future<void> _ensureUserSettingsColumns(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tb_progress_photo (
        pp_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        pp_user_id INTEGER NOT NULL,
        pp_category TEXT NOT NULL DEFAULT 'Front',
        pp_file_path TEXT NOT NULL,
        pp_taken_at TEXT NOT NULL,
        pp_notes TEXT,
        pp_is_private INTEGER NOT NULL DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');
    final cols = await db.rawQuery('PRAGMA table_info(tb_user_settings)');
    final names = cols.map((r) => r['name']?.toString()).toSet();
    if (!names.contains('us_goal_weight_kg')) {
      await db.execute(
        'ALTER TABLE tb_user_settings ADD COLUMN us_goal_weight_kg REAL',
      );
    }
    if (!names.contains('us_measurement_unit')) {
      await db.execute(
        "ALTER TABLE tb_user_settings ADD COLUMN us_measurement_unit TEXT NOT NULL DEFAULT 'cm'",
      );
    }
    if (!names.contains('us_workout_reminder_enabled')) {
      await db.execute(
        'ALTER TABLE tb_user_settings ADD COLUMN us_workout_reminder_enabled INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!names.contains('us_workout_reminder_days')) {
      await db.execute(
        "ALTER TABLE tb_user_settings ADD COLUMN us_workout_reminder_days TEXT NOT NULL DEFAULT '1,3,5'",
      );
    }
    if (!names.contains('us_workout_reminder_time')) {
      await db.execute(
        "ALTER TABLE tb_user_settings ADD COLUMN us_workout_reminder_time TEXT NOT NULL DEFAULT '18:00'",
      );
    }
    if (!names.contains('us_weight_reminder_enabled')) {
      await db.execute(
        'ALTER TABLE tb_user_settings ADD COLUMN us_weight_reminder_enabled INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!names.contains('us_weight_reminder_days')) {
      await db.execute(
        "ALTER TABLE tb_user_settings ADD COLUMN us_weight_reminder_days TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7'",
      );
    }
    if (!names.contains('us_weight_reminder_time')) {
      await db.execute(
        "ALTER TABLE tb_user_settings ADD COLUMN us_weight_reminder_time TEXT NOT NULL DEFAULT '08:00'",
      );
    }
  }

  @visibleForTesting
  static Future<void> createTables(Database db, int version) async {
    await db.execute('DROP VIEW IF EXISTS vw_routine_full;');

    await db.execute('''
      CREATE TABLE tb_person_mtr (
        person_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        person_name TEXT,
        person_email TEXT,
        person_user_name TEXT,
        person_user_password TEXT,
        person_user_created_date TEXT,
        person_sex INTEGER,
        person_dob TEXT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_exercise_mtr (
        exercise_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        exercise_name TEXT,
        exercise_image_url TEXT,
        exercise_etm_id INTEGER,
        exercise_equipments TEXT,
        exercise_primary_muscle TEXT,
        exercise_other_muscle TEXT,
        exercise_measurement_flag INTEGER,
        exercise_instructions TEXT,
        exercise_is_custom INTEGER NOT NULL DEFAULT 0,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_exercise_type_mtr (
        etm_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        etm_name TEXT,
        etm_has_reps INTEGER,
        etm_has_weight INTEGER,
        etm_has_negative_weight INTEGER,
        etm_has_duration INTEGER,
        etm_has_distance INTEGER,
        etm_notes TEXT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_exercise_muscle (
        em_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        em_exercise_id INTEGER NOT NULL REFERENCES tb_exercise_mtr(exercise_id) ON DELETE CASCADE,
        em_muscle_name TEXT NOT NULL,
        em_is_primary INTEGER NOT NULL DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_routine_folder (
        rf_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        rf_name TEXT NOT NULL,
        rf_user_id INTEGER NOT NULL,
        rf_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_routine_header (
        rh_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        rh_name TEXT,
        rh_created_person_id INTEGER,
        rh_scope INTEGER,
        rh_folder_id INTEGER REFERENCES tb_routine_folder(rf_id) ON DELETE SET NULL,
        rh_order INTEGER NOT NULL DEFAULT 0,
        rh_create_date DATETIME,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_routine_detail (
        rd_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        rd_rh_id INTEGER REFERENCES tb_routine_header(rh_id),
        rd_exercise_id INTEGER REFERENCES tb_exercise_mtr(exercise_id),
        rd_exercise_type_id INTEGER DEFAULT 0,
        rd_order INTEGER NOT NULL DEFAULT 0,
        rd_superset_group INTEGER,
        rd_rest_timer INTEGER,
        rd_rest_timer_on INTEGER DEFAULT 0,
        rd_notes TEXT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_routine_set (
        rs_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        rs_rd_id INTEGER REFERENCES tb_routine_detail(rd_id),
        rs_set INTEGER,
        rs_weight DOUBLE,
        rs_reps INTEGER,
        rs_distance INTEGER,
        rs_duration INTEGER,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_workout_session (
        ws_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        ws_rh_id INTEGER REFERENCES tb_routine_header(rh_id),
        ws_routine_name TEXT,
        ws_user_id INTEGER,
        ws_start_time DATETIME,
        ws_end_time DATETIME,
        ws_status INTEGER,
        ws_total_volume DOUBLE,
        ws_total_sets INTEGER,
        ws_total_duration DOUBLE,
        ws_notes TEXT,
        ws_paused_ms INTEGER NOT NULL DEFAULT 0,
        ws_is_paused INTEGER NOT NULL DEFAULT 0,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_workout_exercise (
        we_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        we_ws_id INTEGER REFERENCES tb_workout_session(ws_id),
        we_exercise_id INTEGER REFERENCES tb_exercise_mtr(exercise_id),
        we_order INTEGER,
        we_notes TEXT,
        we_is_skipped INTEGER NOT NULL DEFAULT 0,
        we_superset_group INTEGER,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_workout_set (
        wset_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        wset_we_id INTEGER REFERENCES tb_workout_exercise(we_id),
        wset_rs_id INTEGER REFERENCES tb_routine_set(rs_id),
        wset_set INTEGER,
        wset_actual_reps INTEGER,
        wset_actual_weight DOUBLE,
        wset_actual_duration DOUBLE,
        wset_actual_distance INTEGER,
        wset_set_type TEXT DEFAULT 'normal',
        wset_rpe REAL,
        wset_is_completed INTEGER DEFAULT 0,
        wset_completed_at TEXT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tb_workout_media (
        wm_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        wm_ws_id INTEGER REFERENCES tb_workout_session(ws_id),
        wm_url TEXT,
        wm_type INTEGER,
        wm_person_id INTEGER REFERENCES tb_person_mtr(person_id),
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await _createNewDomainTables(db);
    await _createRoutineFullView(db);
    await _createIndexes(db);
  }

  static Future<void> _createNewDomainTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tb_exercise_muscle (
        em_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        em_exercise_id INTEGER NOT NULL REFERENCES tb_exercise_mtr(exercise_id) ON DELETE CASCADE,
        em_muscle_name TEXT NOT NULL,
        em_is_primary INTEGER NOT NULL DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tb_body_weight (
        bw_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        bw_user_id INTEGER NOT NULL,
        bw_weight_kg REAL NOT NULL,
        bw_recorded_at TEXT NOT NULL,
        bw_notes TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tb_body_measurement (
        bm_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        bm_user_id INTEGER NOT NULL,
        bm_part_name TEXT NOT NULL,
        bm_value REAL NOT NULL,
        bm_unit TEXT NOT NULL DEFAULT 'cm',
        bm_recorded_at TEXT NOT NULL,
        bm_notes TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tb_user_settings (
        us_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        us_user_id INTEGER NOT NULL UNIQUE,
        us_weight_unit TEXT NOT NULL DEFAULT 'kg',
        us_measurement_unit TEXT NOT NULL DEFAULT 'cm',
        us_distance_unit TEXT NOT NULL DEFAULT 'km',
        us_theme_mode TEXT NOT NULL DEFAULT 'system',
        us_notifications_enabled INTEGER NOT NULL DEFAULT 1,
        us_language TEXT NOT NULL DEFAULT 'English',
        us_default_rest_seconds INTEGER NOT NULL DEFAULT 90,
        us_weekly_goal INTEGER NOT NULL DEFAULT 4,
        us_week_start_day INTEGER NOT NULL DEFAULT 1,
        us_goal_weight_kg REAL,
        us_workout_reminder_enabled INTEGER NOT NULL DEFAULT 0,
        us_workout_reminder_days TEXT NOT NULL DEFAULT '1,3,5',
        us_workout_reminder_time TEXT NOT NULL DEFAULT '18:00',
        us_weight_reminder_enabled INTEGER NOT NULL DEFAULT 0,
        us_weight_reminder_days TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
        us_weight_reminder_time TEXT NOT NULL DEFAULT '08:00',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tb_progress_photo (
        pp_id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT,
        pp_user_id INTEGER NOT NULL,
        pp_category TEXT NOT NULL DEFAULT 'Front',
        pp_file_path TEXT NOT NULL,
        pp_taken_at TEXT NOT NULL,
        pp_notes TEXT,
        pp_is_private INTEGER NOT NULL DEFAULT 1,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
        deleted_at TEXT
      )
    ''');
  }

  static Future<void> _createRoutineFullView(DatabaseExecutor db) async {
    await db.execute('DROP VIEW IF EXISTS vw_routine_full;');
    await db.execute('''
      CREATE VIEW IF NOT EXISTS vw_routine_full AS
      SELECT 
        rh.rh_id AS routine_id,
        rh.rh_name AS routine_name,
        rh.rh_created_person_id AS routine_created_person_id,
        rh.rh_scope AS routine_scope,
        rh.rh_folder_id AS routine_folder_id,
        rh.rh_order AS routine_order,
        rh.rh_create_date AS routine_create_date,

        rd.rd_id AS workout_id,
        rd.rd_rh_id AS workout_routine_id,
        rd.rd_exercise_id AS exercise_id,
        em.exercise_name AS exercise_name,
        em.exercise_etm_id AS exercise_type_id,
        rd.rd_order AS exercise_seq_no,
        rd.rd_superset_group AS superset_group,
        rd.rd_notes AS exercise_note,
        rd.rd_rest_timer AS exercise_rest_time,
        rd.rd_rest_timer_on AS exercise_rest_timer_on,

        rs.rs_id AS set_id,
        rs.rs_rd_id AS set_routine_detail_id,
        rs.rs_set AS set_count,
        rs.rs_weight AS set_weight,
        rs.rs_reps AS set_reps_count,
        rs.rs_distance AS set_distance,
        rs.rs_duration AS set_duration,
        pm.person_user_name AS created_person_name,
        pm.person_id AS user_id,

        wset.wset_set,
        wset.wset_actual_reps AS actual_reps_count,
        wset.wset_actual_weight AS actual_weight,
        wset.wset_actual_distance AS actual_distance,
        wset.wset_actual_duration AS actual_duration,
        ws.ws_start_time AS workout_start_time, 
        ws.ws_end_time AS workout_end_time,
        ws.ws_total_duration AS ws_tot_duration,
        ws.ws_total_volume AS ws_tot_volume, 
        ws.ws_total_sets AS ws_tot_sets

      FROM tb_routine_header rh
      LEFT JOIN tb_routine_detail rd
        ON rh.rh_id = rd.rd_rh_id AND rd.deleted_at IS NULL
      LEFT JOIN tb_person_mtr pm
        ON pm.person_id = rh.rh_created_person_id AND pm.deleted_at IS NULL
      LEFT JOIN tb_exercise_mtr em
        ON em.exercise_id = rd.rd_exercise_id AND em.deleted_at IS NULL
      LEFT JOIN tb_routine_set rs
        ON rd.rd_id = rs.rs_rd_id AND rs.deleted_at IS NULL
      LEFT JOIN tb_workout_session ws
        ON ws.ws_id = (
          SELECT MAX(ws2.ws_id)
          FROM tb_workout_session ws2
          WHERE ws2.ws_rh_id = rh.rh_id
            AND ws2.ws_status = 1
            AND ws2.deleted_at IS NULL
        )
      LEFT JOIN tb_workout_exercise we
        ON we.we_ws_id = ws.ws_id
        AND we.we_exercise_id = em.exercise_id
        AND we.deleted_at IS NULL
      LEFT JOIN tb_workout_set wset
        ON wset.wset_we_id = we.we_id
        AND wset.wset_rs_id = rs.rs_id
        AND wset.deleted_at IS NULL
      WHERE rh.deleted_at IS NULL
      ORDER BY rh.rh_order, rh.rh_id, rd.rd_order, rd.rd_id, rs.rs_id;
    ''');
  }

  static Future<void> _createIndexes(DatabaseExecutor db) async {
    // Existing FK indexes
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_routine_detail_rh_id ON tb_routine_detail(rd_rh_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_routine_set_rd_id ON tb_routine_set(rs_rd_id);',
    );

    // Analytics & FK indexes
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workout_session_user_time ON tb_workout_session(ws_user_id, ws_start_time);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workout_exercise_ws_id ON tb_workout_exercise(we_ws_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workout_exercise_ex_id ON tb_workout_exercise(we_exercise_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workout_set_we_id ON tb_workout_set(wset_we_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_exercise_muscle_ex_id ON tb_exercise_muscle(em_exercise_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_body_weight_user_date ON tb_body_weight(bw_user_id, bw_recorded_at);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_body_measurement_user_date ON tb_body_measurement(bm_user_id, bm_recorded_at);',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_routine_folder_user ON tb_routine_folder(rf_user_id, rf_order);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_routine_header_folder ON tb_routine_header(rh_folder_id, rh_order);',
    );

    // Sync UUID unique indexes
    for (final table in const [
      'tb_person_mtr',
      'tb_exercise_mtr',
      'tb_exercise_type_mtr',
      'tb_exercise_muscle',
      'tb_routine_folder',
      'tb_routine_header',
      'tb_routine_detail',
      'tb_routine_set',
      'tb_workout_session',
      'tb_workout_exercise',
      'tb_workout_set',
      'tb_workout_media',
      'tb_body_weight',
      'tb_body_measurement',
      'tb_user_settings',
    ]) {
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_${table}_sync_id ON $table(sync_id);',
      );
    }
  }
}
