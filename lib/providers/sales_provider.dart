import 'package:flutter_riverpod/legacy.dart';
import '../database/database_helper.dart';
import '../models/sale_model.dart';
import '../models/used_gold_purchase_model.dart';
import '../models/product_model.dart';
import '../core/constants/app_constants.dart';

// The state represents a list of recent sales (for the Sales Ledger screen)
class SalesNotifier extends StateNotifier<List<SaleModel>> {
  final DatabaseHelper _db;

  SalesNotifier(this._db) : super([]) {
    // For now, we assume getSales() exists in DB helper or mock the call.
  }

  // --- Logic 1: Standard Sale (Sell New Gold) ---
  Future<bool> processStandardSale({
    required ProductModel product,
    required String customerName,
    required String? customerPhone,
    required double goldPriceAtSale,
    required double totalAmount,
    required double amountPaid,
  }) async {
    try {
      double balance = totalAmount - amountPaid;
      String status = balance <= 0.01 
          ? AppConstants.statusSold 
          : AppConstants.statusMultiPayment;

      // 1. Create Sale Record
      final sale = SaleModel(
        productId: product.id!,
        customerName: customerName,
        customerPhone: customerPhone,
        saleDate: DateTime.now().toIso8601String().split('T')[0], // YYYY-MM-DD
        goldPriceAtSale: goldPriceAtSale,
        totalAmount: totalAmount,
        amountPaid: amountPaid,
        balance: balance,
      );

      await _db.insertSale(sale);

      // 2. Update Product Status
      await _db.updateProductStatus(product.id!, status);

      // 3. Add to local state (optimistic update)
      state = [sale, ...state];
      
      return true;
    } catch (e) {
      print("Error processing standard sale: $e");
      return false;
    }
  }

  // --- Logic 2: Buy Used Gold Only ---
  Future<bool> buyUsedGoldOnly({
    required String sellerName,
    required double weight,
    required double price730,
    required double totalCashPaid,
  }) async {
    try {
      final usedGold = UsedGoldPurchaseModel(
        sellerName: sellerName,
        weight: weight,
        price730AtPurchase: price730,
        totalCashPaid: totalCashPaid,
        status: AppConstants.usedStatusInStore, // Goes into 730 pool
      );

      await _db.insertUsedGold(usedGold);
      return true;
    } catch (e) {
      print("Error buying used gold: $e");
      return false;
    }
  }

}

// The Provider definition
final salesProvider = StateNotifierProvider<SalesNotifier, List<SaleModel>>((ref) {
  return SalesNotifier(DatabaseHelper());
});