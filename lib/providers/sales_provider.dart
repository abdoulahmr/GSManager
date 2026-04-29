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
    _loadRecentSales();
  }

  Future<void> _loadRecentSales() async {
    // Ideally, limit this to the last 50 or so for performance
    try {
      // For now, we assume getSales() exists in DB helper (we will add it or mock the call)
      // If getSales isn't in DB helper yet, we can leave this empty or implement it.
      // Let's assume the UI will fetch sales on demand or we implement a basic fetch here.
      // state = await _db.getSales(); // Placeholder
    } catch (e) {
      print("Error loading sales: $e");
    }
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

  // --- Logic 3: Trade-In (Sell New + Buy Used) ---
  // Calculates the net cash flow and records both transactions
  Future<bool> processTradeIn({
    required ProductModel newGoldProduct,
    required String customerName,
    required String? customerPhone,
    required double goldPriceForNewGold,
    
    // Used Gold Details
    required double usedGoldWeight,
    required double price730ForUsedGold,
    
    // Payment Details
    required double amountPaid, // Cash actually handed over by customer
    
  }) async {
    try {
      // 1. Calculate Values
      double newGoldCost = newGoldProduct.weight * goldPriceForNewGold;
      double usedGoldValue = usedGoldWeight * price730ForUsedGold;
      
      double netTotalAmount = newGoldCost - usedGoldValue; // What customer effectively owes
      double balance = netTotalAmount - amountPaid;
      
      // If balance is negative, the Store owes the Customer money.
      // If positive, Customer owes Store money.
      
      String status = (balance.abs() <= 0.01) 
          ? AppConstants.statusSold 
          : AppConstants.statusMultiPayment;

      // 2. Record Sale of New Gold
      final sale = SaleModel(
        productId: newGoldProduct.id!,
        customerName: customerName,
        customerPhone: customerPhone,
        saleDate: DateTime.now().toIso8601String().split('T')[0],
        goldPriceAtSale: goldPriceForNewGold,
        totalAmount: netTotalAmount, // The net amount on the invoice
        amountPaid: amountPaid,
        balance: balance,
      );

      await _db.insertSale(sale);

      // 3. Update Product Status
      await _db.updateProductStatus(newGoldProduct.id!, status);

      // 4. Record Purchase of Used Gold (Add to 730 Pool)
      final usedGold = UsedGoldPurchaseModel(
        sellerName: customerName, // Assuming seller is the customer
        weight: usedGoldWeight,
        price730AtPurchase: price730ForUsedGold,
        totalCashPaid: usedGoldValue, // Value given in exchange for goods
        status: AppConstants.usedStatusInStore,
      );

      await _db.insertUsedGold(usedGold);

      // 5. Update State
      state = [sale, ...state];
      
      return true;
    } catch (e) {
      print("Error processing trade-in: $e");
      return false;
    }
  }
}

// The Provider definition
final salesProvider = StateNotifierProvider<SalesNotifier, List<SaleModel>>((ref) {
  return SalesNotifier(DatabaseHelper());
});