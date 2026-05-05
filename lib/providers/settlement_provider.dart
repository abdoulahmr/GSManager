import 'package:flutter_riverpod/legacy.dart';
import '../database/database_helper.dart';
import '../models/used_gold_purchase_model.dart';
import '../models/gold_settlement_model.dart';
import '../models/cash_settlement_model.dart';

// State holds a list of Used Gold Purchases (The 730 Ledger)
class SettlementNotifier extends StateNotifier<List<UsedGoldPurchaseModel>> {
  final DatabaseHelper _db;

  Future<void> deleteUsedGold(int id) async {
    try {
      await _db.deleteUsedGoldPurchase(id);
      // Reload the list to remove item from UI
      await _loadLedger();
    } catch (e) {
      print("Error deleting used gold: $e");
    }
  }

  SettlementNotifier(this._db) : super([]) {
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    try {
      final ledger = await _db.getUsedGoldLedger();
      state = ledger;
    } catch (e) {
      print("Error loading used gold ledger: $e");
    }
  }

  // Public method to refresh state
  Future<void> refresh() async {
    await _loadLedger();
  }

  Future<void> updateUsedGoldStatus(int id, String newStatus) async {
    try {
      final db = await _db.database;
      await db.update(
        'used_gold_purchases',
        {'status': newStatus},
        where: 'ug_id = ?',
        whereArgs: [id],
      );
      await _loadLedger();
    } catch (e) {
      print("Error updating used gold status: $e");
    }
  }

  // --- Action: Pay Gold Debt ---
  Future<bool> payGoldDebt({
    required int supplierId,
    required double rawWeightSent,
    required double supplierCreditedWeight, // FIXED: Match screen call
    required int targetKarat,
  }) async {
    try {
      final settlement = GoldSettlementModel(
        supplierId: supplierId,
        date: DateTime.now().toIso8601String().split('T')[0],
        rawWeightSent: rawWeightSent,
        supplierCreditedWeight: supplierCreditedWeight,
        targetKarat: targetKarat,
      );

      await _db.insertGoldSettlement(settlement);
      
      return true;
    } catch (e) {
      print("Error paying gold debt: $e");
      return false;
    }
  }

  // --- Action: Pay Cash Debt ---
  Future<bool> payCashDebt({
    required int supplierId,
    required int inboundId,
    required double amount,
  }) async {
    try {
      final settlement = CashSettlementModel(
        supplierId: supplierId,
        inboundId: inboundId,
        amount: amount,
        date: DateTime.now().toIso8601String().split('T')[0],
      );

      await _db.insertCashSettlement(settlement);
      return true;
    } catch (e) {
      print("Error paying cash debt: $e");
      return false;
    }
  }
  
}

// The Provider definition
final settlementProvider = StateNotifierProvider<SettlementNotifier, List<UsedGoldPurchaseModel>>((ref) {
  return SettlementNotifier(DatabaseHelper());
});
