import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../../core/constants/app_strings.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppStrings.dbName);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Create a metadata migrations tracker table
    await db.execute('''
      CREATE TABLE ${AppStrings.tableMigrations} (
        version INTEGER PRIMARY KEY,
        applied_at TEXT NOT NULL
      )
    ''');

    // 2. Run sequential migrations up to target version
    await _runMigrations(db, 0, version);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _runMigrations(db, oldVersion, newVersion);
  }

  Future<void> _runMigrations(Database db, int fromVersion, int toVersion) async {
    final migrations = <int, Future<void> Function(Database)>{
      1: _migrationV1,
    };

    for (int i = fromVersion + 1; i <= toVersion; i++) {
      if (migrations.containsKey(i)) {
        await migrations[i]!(db);
        await db.insert(AppStrings.tableMigrations, {
          'version': i,
          'applied_at': DateTime.now().toIso8601String(),
        });
      }
    }
  }

  /// Version 1 Migration: Creates sessions, log_entries, and pricing tables, plus indexes.
  Future<void> _migrationV1(Database db) async {
    // Create 'sessions' table
    await db.execute('''
      CREATE TABLE ${AppStrings.tableSessions} (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_synced INTEGER DEFAULT 0
      )
    ''');

    // Create 'log_entries' table
    await db.execute('''
      CREATE TABLE ${AppStrings.tableEntries} (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        row_number INTEGER NOT NULL,
        circumference_inches REAL NOT NULL,
        length_feet REAL NOT NULL,
        cft REAL NOT NULL,
        log_class TEXT NOT NULL,
        is_class_overridden INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (session_id) REFERENCES ${AppStrings.tableSessions} (id) ON DELETE CASCADE
      )
    ''');

    // Create 'pricing' table
    await db.execute('''
      CREATE TABLE ${AppStrings.tablePricing} (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        class_a_rate REAL DEFAULT 0,
        class_b_rate REAL DEFAULT 0,
        second_class_rate REAL DEFAULT 0,
        third_class_rate REAL DEFAULT 0,
        deduction_amount REAL DEFAULT 0,
        deduction_comment TEXT,
        total_amount REAL DEFAULT 0,
        final_total REAL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (session_id) REFERENCES ${AppStrings.tableSessions} (id) ON DELETE CASCADE
      )
    ''');

    // Create Indexes
    await db.execute('CREATE INDEX idx_log_entries_session_id ON ${AppStrings.tableEntries}(session_id)');
    await db.execute('CREATE INDEX idx_sessions_updated_at ON ${AppStrings.tableSessions}(updated_at)');
  }

  /// Clear all tables (for testing purposes only, guarded by kDebugMode)
  Future<void> clearAll() async {
    if (!kDebugMode) return;

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(AppStrings.tableEntries);
      await txn.delete(AppStrings.tablePricing);
      await txn.delete(AppStrings.tableSessions);
      await txn.delete(AppStrings.tableMigrations);
    });
  }
}
