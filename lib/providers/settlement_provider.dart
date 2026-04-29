import 'package:flutter_riverpod/legacy.dart';
import '../database/database_helper.dart';
import '../models/used_gold_purchase_model.dart';
import '../models/gold_settlement_model.dart';
import '../models/cash_settlement_model.dart';

// State holds the list of Used Gold Purchases (The 730 Ledger)
class SettlementNotifier extends StateNotifier<List<UsedGoldPurchaseModel>> {
  final DatabaseHelper _db;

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

  // Refresh the ledger manually (e.g., after a new purchase)
  Future<void> refreshLedger() async {
    await _loadLedger();
  }

  // --- Action: Pay Gold Debt ---
  // Owner sends 730 gold to supplier, receives credit for 750/705
  Future<bool> payGoldDebt({
    required int supplierId,
    required double rawWeightSent,    // The 730 weight being sent
    required double creditedWeight,    // The weight the supplier accepts (750/705)
    required int targetKarat,          // 750 or 705
  }) async {
    try {
      final settlement = GoldSettlementModel(
        supplierId: supplierId,
        date: DateTime.now().toIso8601String().split('T')[0],
        rawWeightSent: rawWeightSent,
        supplierCreditedWeight: creditedWeight,
        targetKarat: targetKarat,
      );

      await _db.insertGoldSettlement(settlement);
      
      // Note: In a real app, you would likely update specific UsedGoldPurchase records 
      // to status='SentToSupplier' here. 
      // For this architecture, we assume the user marks items as 'Sent' in the Ledger screen 
      // to match the physical inventory.
      
      return true;
    } catch (e) {
      print("Error paying gold debt: $e");
      return false;
    }
  }

  // --- Action: Pay Cash Debt ---
  // Owner pays the Manufacturing Bill (Cash)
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

  // --- Helper: Update Status of a Used Gold Record ---
  // Used in the "Used Gold Ledger" screen to toggle between In-Store and Sent
  Future<void> updateUsedGoldStatus(int id, String newStatus) async {
    try {
      // We need a way to update this. Since we didn't add a specific method 
      // in database_helper.dart for this, we will use a generic rawUpdate call 
      // or assume the user adds 'updateUsedGoldStatus' to the helper.
      // To keep this provider independent, I will execute the raw SQL here.
      
      final db = await _db.database;
      await db.update(
        'used_gold_purchases', // Hardcoded table name for brevity or use DbConstants
        {'status': newStatus},
        where: 'ug_id = ?', // Using column name
        whereArgs: [id],
      );

      // Refresh the state
      await _loadLedger();
    } catch (e) {
      print("Error updating used gold status: $e");
    }
  }
}

// The Provider definition
final settlementProvider = StateNotifierProvider<SettlementNotifier, List<UsedGoldPurchaseModel>>((ref) {
  return SettlementNotifier(DatabaseHelper());
});