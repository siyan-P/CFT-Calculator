import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/local_pricing_model.dart';
import '../../../core/constants/app_strings.dart';

@injectable
class PricingDao {
  final AppDatabase _appDb;

  PricingDao() : _appDb = AppDatabase.instance;

  /// Helper to refresh the parent session's timestamp.
  Future<void> _updateSessionTimestamp(DatabaseExecutor db, String sessionId) async {
    await db.update(
      AppStrings.tableSessions,
      {'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  /// Inserts or updates the pricing rates for a session, and refreshes the parent session timestamp.
  Future<void> insertOrUpdatePricing(LocalPricingModel pricing) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      await txn.insert(
        AppStrings.tablePricing,
        pricing.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _updateSessionTimestamp(txn, pricing.sessionId);
    });
  }

  /// Retrieves pricing rates for a specific session.
  Future<LocalPricingModel?> getPricingBySessionId(String sessionId) async {
    final db = await _appDb.database;
    final List<Map<String, dynamic>> maps = await db.query(
      AppStrings.tablePricing,
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
    if (maps.isEmpty) return null;
    return LocalPricingModel.fromMap(maps.first);
  }
}
