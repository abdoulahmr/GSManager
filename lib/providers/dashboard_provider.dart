import 'package:flutter_riverpod/legacy.dart';
import '../database/database_helper.dart';

// We use a simple class to hold the aggregated Dashboard data
class DashboardData {
  final double totalGoldDebt;
  final double totalCashDebt;
  final double available730Pool;
  final List<Map<String, dynamic>> supplierDebts; // Detailed list per supplier
  final bool isLoading;

  DashboardData({
    required this.totalGoldDebt,
    required this.totalCashDebt,
    required this.available730Pool,
    required this.supplierDebts,
    this.isLoading = false,
  });

  // Initial state
  factory DashboardData.initial() {
    return DashboardData(
      totalGoldDebt: 0.0,
      totalCashDebt: 0.0,
      available730Pool: 0.0,
      supplierDebts: [],
      isLoading: true,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardData> {
  final DatabaseHelper _db;

  DashboardNotifier(this._db) : super(DashboardData.initial()) {
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    state = DashboardData.initial(); // Set loading to true

    try {
      // 1. Get all suppliers
      final suppliers = await _db.getSuppliers();
      
      double totalGold = 0.0;
      double totalCash = 0.0;
      List<Map<String, dynamic>> debtsList = [];

      // 2. Loop through suppliers to calculate their specific debts
      for (var supplier in suppliers) {
        final debts = await _db.getSupplierDebts(supplier.id!);
        
        double goldDebt = debts['goldDebt'] as double;
        double cashDebt = debts['cashDebt'] as double;

        // Only add to list if they have outstanding debt (optional, but good for UI)
        if (goldDebt > 0.01 || cashDebt > 0.01) {
          debtsList.add({
            'supplier': supplier,
            'goldDebt': goldDebt,
            'cashDebt': cashDebt,
          });
        }

        totalGold += goldDebt;
        totalCash += cashDebt;
      }

      // 3. Get the 730 Pool
      final pool = await _db.getInStore730Pool();

      // 4. Update State
      state = DashboardData(
        totalGoldDebt: totalGold,
        totalCashDebt: totalCash,
        available730Pool: pool.toDouble(),
        supplierDebts: debtsList,
        isLoading: false,
      );

    } catch (e) {
      print("Error loading dashboard: $e");
      state = state.copyWith(isLoading: false); // Stop loading on error
    }
  }

  // Public method to refresh the dashboard (e.g., pull-to-refresh)
  Future<void> refresh() async {
    await _loadDashboardData();
  }
}

// Extension to help with copyWith for the DashboardData class
extension DashboardDataExtension on DashboardData {
  DashboardData copyWith({
    double? totalGoldDebt,
    double? totalCashDebt,
    double? available730Pool,
    List<Map<String, dynamic>>? supplierDebts,
    bool? isLoading,
  }) {
    return DashboardData(
      totalGoldDebt: totalGoldDebt ?? this.totalGoldDebt,
      totalCashDebt: totalCashDebt ?? this.totalCashDebt,
      available730Pool: available730Pool ?? this.available730Pool,
      supplierDebts: supplierDebts ?? this.supplierDebts,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// The Provider definition
final dashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardData>((ref) {
  return DashboardNotifier(DatabaseHelper());
});