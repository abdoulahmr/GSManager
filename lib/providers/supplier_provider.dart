import 'package:flutter_riverpod/legacy.dart';
import '../database/database_helper.dart';
import '../models/supplier_model.dart';

// This StateNotifier holds the list of Suppliers.
// It notifies listeners (UI screens) whenever the list changes.
class SupplierNotifier extends StateNotifier<List<SupplierModel>> {
  final DatabaseHelper _db;

  SupplierNotifier(this._db) : super([]) {
    // Load suppliers immediately when the provider is initialized
    _init();
  }

  Future<void> _init() async {
    await fetchSuppliers();
  }

  // Fetch all suppliers from the database and update the state
  Future<void> fetchSuppliers() async {
    try {
      final suppliers = await _db.getSuppliers();
      state = suppliers;
    } catch (e) {
      // Handle error (e.g., print to console or show a snackbar later)
      print("Error fetching suppliers: $e");
    }
  }

  // Add a new supplier to the database and refresh the list
  Future<void> addSupplier(SupplierModel supplier) async {
    try {
      await _db.insertSupplier(supplier);
      // Refresh the list to include the new supplier
      await fetchSuppliers();
    } catch (e) {
      print("Error adding supplier: $e");
    }
  }
}

// The Provider definition that will be used in the UI
final supplierProvider = StateNotifierProvider<SupplierNotifier, List<SupplierModel>>((ref) {
  return SupplierNotifier(DatabaseHelper());
});