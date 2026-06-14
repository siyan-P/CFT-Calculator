import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/local_entry_model.dart';
import '../../../core/constants/app_strings.dart';

@injectable
class EntryDao {
  final AppDatabase _appDb;

  EntryDao() : _appDb = AppDatabase.instance;

  /// Helper to refresh the parent session's timestamp.
  Future<void> _updateSessionTimestamp(DatabaseExecutor db, String sessionId) async {
    await db.update(
      AppStrings.tableSessions,
      {'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  /// Inserts or updates an entry, and marks parent session as updated.
  Future<void> insertOrUpdateEntry(LocalEntryModel entry) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        AppStrings.tableEntries,
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _updateSessionTimestamp(txn, entry.sessionId);
    });
  }

  /// Retrieves all entries for a specific session ordered by row_number.
  Future<List<LocalEntryModel>> getEntriesBySessionId(String sessionId) async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tableEntries,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'row_number ASC',
    );
    return List.generate(maps.length, (i) => LocalEntryModel.fromMap(maps[i]));
  }

  /// Deletes a single entry and refreshes the parent session timestamp.
  Future<void> deleteEntry(String id) async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tableEntries,
      columns: ['session_id'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final sessionId = maps.first['session_id'] as String;
      await db.transaction((txn) async {
        await txn.delete(
          AppStrings.tableEntries,
          where: 'id = ?',
          whereArgs: [id],
        );
        await _updateSessionTimestamp(txn, sessionId);
      });
    }
  }

  /// Deletes all entries for a session and refreshes session timestamp.
  Future<void> deleteAllEntriesForSession(String sessionId) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      await txn.delete(
        AppStrings.tableEntries,
        where: 'session_id = ?',
        whereArgs: [sessionId],
      );
      await _updateSessionTimestamp(txn, sessionId);
    });
  }

  /// Overrides the log classification for an entry manually.
  Future<void> updateClassOverride(String entryId, String newClass) async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tableEntries,
      columns: ['session_id'],
      where: 'id = ?',
      whereArgs: [entryId],
    );

    if (maps.isNotEmpty) {
      final sessionId = maps.first['session_id'] as String;
      await db.transaction((txn) async {
        await txn.update(
          AppStrings.tableEntries,
          {
            'log_class': newClass,
            'is_class_overridden': 1,
          },
          where: 'id = ?',
          whereArgs: [entryId],
        );
        await _updateSessionTimestamp(txn, sessionId);
      });
    }
  }

  /// Batch inserts entries inside a transaction for fast local storage commits.
  Future<void> insertEntriesBatch(List<LocalEntryModel> entries, String sessionId) async {
    if (entries.isEmpty) return;
    final db = await _appDb.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final entry in entries) {
        batch.insert(
          AppStrings.tableEntries,
          entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
      await _updateSessionTimestamp(txn, sessionId);
    });
  }
}
