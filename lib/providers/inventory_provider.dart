import 'package:flutter_riverpod/legacy.dart';
import '../database/database_helper.dart';
import '../models/inbound_model.dart';
import '../models/product_model.dart';

// The state is a List of available Products.
class InventoryNotifier extends StateNotifier<List<ProductModel>> {
  final DatabaseHelper _db;

  InventoryNotifier(this._db) : super([]) {
    // Load available products when the app starts
    _loadAvailableProducts();
  }

  Future<void> _loadAvailableProducts() async {
    try {
      final products = await _db.getAvailableProducts();
      // Sort by ID or Date descending to show newest first
      products.sort((a, b) => b.id!.compareTo(a.id!));
      state = products;
    } catch (e) {
      print("Error loading inventory: $e");
    }
  }

  // --- CHANGED: Made this public so Sales Screen can call it ---
  Future<void> refresh() async {
    await _loadAvailableProducts();
  }

  // Method to create a new Inbound shipment (Phase 1: Get Supply)
  Future<void> createNewInbound(InboundModel inbound, List<ProductModel> products) async {
    try {
      // 1. Insert into DB (Transaction)
      await _db.insertInboundWithProducts(inbound, products);
      
      // 2. Refresh the available products list
      await _loadAvailableProducts();
    } catch (e) {
      print("Error creating inbound: $e");
      rethrow; // Re-throw to let UI handle the error (e.g., show snackbar)
    }
  }

  // Method to mark a product as Sold or Multi-Payment (Phase 2: Sell)
  Future<void> updateProductStatus(int productId, String newStatus) async {
    try {
      await _db.updateProductStatus(productId, newStatus);
      
      // If the status is no longer 'Available', remove it from the current list state
      // or refresh the whole list to be safe.
      await _loadAvailableProducts();
    } catch (e) {
      print("Error updating product status: $e");
    }
  }
}

// The Provider definition
final inventoryProvider = StateNotifierProvider<InventoryNotifier, List<ProductModel>>((ref) {
  return InventoryNotifier(DatabaseHelper());
});