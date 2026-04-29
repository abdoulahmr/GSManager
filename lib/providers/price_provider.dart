import 'package:flutter_riverpod/legacy.dart';
import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/price_log_model.dart';

// State holds a list of Price Logs
class PriceNotifier extends StateNotifier<List<PriceLogModel>> {
  final DatabaseHelper _db;

  PriceNotifier(this._db) : super([]) {
    _fetchPrices();
  }

  Future<void> _fetchPrices() async {
    try {
      // Get the database instance
      final db = await _db.database;
      
      // Query all price logs, sorted by date descending (newest first)
      final List<Map<String, dynamic>> maps = await db.query(
        DbConstants.tablePriceLogs,
        orderBy: '${DbConstants.colPriceLogDate} DESC',
      );
      
      state = maps.map((map) => PriceLogModel.fromMap(map)).toList();
    } catch (e) {
      print("Error fetching prices: $e");
    }
  }

  // Add a new price log
  Future<void> addPriceLog(PriceLogModel priceLog) async {
    try {
      final db = await _db.database;
      await db.insert(DbConstants.tablePriceLogs, priceLog.toMap());
      
      // Refresh the list
      await _fetchPrices();
    } catch (e) {
      print("Error adding price log: $e");
    }
  }

  // Helper: Get the most recent price for a specific Karat (e.g., 750, 705)
  // Returns null if no price is found
  Future<double?> getLatestPriceForKarat(int karat) async {
    try {
      final db = await _db.database;
      
      final List<Map<String, dynamic>> result = await db.query(
        DbConstants.tablePriceLogs,
        where: '${DbConstants.colPriceLogKarat} = ?',
        whereArgs: [karat],
        orderBy: '${DbConstants.colPriceLogDate} DESC',
        limit: 1, // Only get the very latest one
      );

      if (result.isNotEmpty) {
        return result.first[DbConstants.colPriceLogPrice] as double;
      }
      return null;
    } catch (e) {
      print("Error getting latest price: $e");
      return null;
    }
  }
}

// The Provider definition
final priceProvider = StateNotifierProvider<PriceNotifier, List<PriceLogModel>>((ref) {
  return PriceNotifier(DatabaseHelper());
});