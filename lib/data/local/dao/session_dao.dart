import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/local_session_model.dart';
import '../../../core/constants/app_strings.dart';

@injectable
class SessionDao {
  final AppDatabase _appDb;

  SessionDao() : _appDb = AppDatabase.instance;

  /// Inserts or updates a session. Automatically sets updated_at.
  Future<void> insertOrUpdateSession(LocalSessionModel session) async {
    final db = await _appDb.database;
    final updatedSession = session.copyWith(
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );

    await db.insert(
      AppStrings.tableSessions,
      updatedSession.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Fetches a session by its unique ID.
  Future<LocalSessionModel?> getSessionById(String id) async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tableSessions,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return LocalSessionModel.fromMap(maps.first);
  }

  /// Fetches all sessions ordered by updated_at descending.
  Future<List<LocalSessionModel>> getAllSessions() async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tableSessions,
      orderBy: 'updated_at DESC',
    );
    return List.generate(maps.length, (i) => LocalSessionModel.fromMap(maps[i]));
  }

  /// Deletes a session. (Cascade deletes entries & pricing via Foreign Keys).
  Future<void> deleteSession(String id) async {
    final db = await _appDb.database;
    await db.delete(
      AppStrings.tableSessions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Fetches all unsynced sessions (is_synced = 0).
  Future<List<LocalSessionModel>> getUnsyncedSessions() async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tableSessions,
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'updated_at DESC',
    );
    return List.generate(maps.length, (i) => LocalSessionModel.fromMap(maps[i]));
  }
}
