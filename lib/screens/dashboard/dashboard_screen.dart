import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/dashboard_provider.dart';
import '../../models/supplier_model.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the dashboard data to rebuild UI when data changes
    final dashboardData = ref.watch(dashboardProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ref.read(dashboardProvider.notifier).refresh();
        },
        child: const Icon(Icons.replay),
      ),
      body: dashboardData.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Section 1: Key Metrics ---
                    const Text(
                      'المقاييس الرئيسية',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            context,
                            title: 'إجمالي ديون الذهب',
                            value: '${dashboardData.totalGoldDebt.toStringAsFixed(2)} g',
                            color: Colors.orange,
                            icon: Icons.warning_amber_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            context,
                            title: 'إجمالي الدين النقدي',
                            value: 'دج ${dashboardData.totalCashDebt.toStringAsFixed(2)}',
                            color: Colors.red,
                            icon: Icons.money_off,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildMetricCard(
                      context,
                      title: 'اجمالي الذهب المستعمل في الخزنة',
                      value: '${dashboardData.available730Pool.toStringAsFixed(2)} g',
                      color: Colors.green,
                      icon: Icons.inventory_2,
                      fullWidth: true,
                    ),
                    
                    const SizedBox(height: 30),

                    // --- Section 2: Supplier Debts ---
                    const Text(
                      'الديون المستحقة حسب المورد',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    
                    if (dashboardData.supplierDebts.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: Text(
                            'لا توجد ديون مستحقة.',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true, // Important for inside SingleChildScrollView
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: dashboardData.supplierDebts.length,
                        itemBuilder: (context, index) {
                          final debtData = dashboardData.supplierDebts[index];
                          final supplier = debtData['supplier'] as SupplierModel;
                          final goldDebt = debtData['goldDebt'] as double;
                          final cashDebt = debtData['cashDebt'] as double;

                          return _buildSupplierDebtCard(
                            supplier: supplier,
                            goldDebt: goldDebt,
                            cashDebt: cashDebt,
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildMetricCard(BuildContext context,
      {required String title,
      required String value,
      required Color color,
      required IconData icon,
      bool fullWidth = false}) {
    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(16),
        width: fullWidth ? double.infinity : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupplierDebtCard({
    required SupplierModel supplier,
    required double goldDebt,
    required double cashDebt,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.grey[200],
          child: Text(supplier.name[0]),
        ),
        title: Text(
          supplier.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
            'Type: ${supplier.type}'), // Showing supplier type for context
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (goldDebt > 0.01)
              Text(
                'G: ${goldDebt.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
              ),
            if (cashDebt > 0.01)
              Text(
                'C: DA ${cashDebt.toStringAsFixed(0)}',
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            if (goldDebt <= 0.01 && cashDebt <= 0.01)
              const Text('Clear', style: TextStyle(color: Colors.green)),
          ],
        ),
      ),
    );
  }
}