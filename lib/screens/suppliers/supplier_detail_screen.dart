import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/supplier_model.dart';
import 'cash_settlement_screen.dart';
import 'gold_settlement_screen.dart';
import 'supplier_history_screen.dart';

class SupplierDetailScreen extends StatelessWidget {
  final SupplierModel supplier;

  const SupplierDetailScreen({super.key, required this.supplier});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(supplier.name),
      ),
      body: FutureBuilder<Map<String, double>>(
        future: DatabaseHelper().getSupplierDebts(supplier.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final debts = snapshot.data!;
          final goldDebt = debts['goldDebt'] ?? 0.0;
          final cashDebt = debts['cashDebt'] ?? 0.0;

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // --- Profile Info ---
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Icon(Icons.account_circle, size: 50, color: Colors.blue[700]),
                      const SizedBox(height: 10),
                      Text(
                        supplier.name,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        supplier.phone ?? 'No Phone',
                        style: const TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      const SizedBox(height: 10),
                      Chip(
                        label: Text(supplier.type),
                        backgroundColor: Colors.blue[100],
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // --- Debt Summary ---
              const Text(
                'Outstanding Debts',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _buildDebtCard(
                      context,
                      title: 'Gold Debt',
                      value: '${goldDebt.toStringAsFixed(2)} g',
                      icon: Icons.warning_amber_rounded,
                      color: Colors.orange,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => GoldSettlementScreen(supplier: supplier),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDebtCard(
                      context,
                      title: 'Cash Debt',
                      value: 'DA${cashDebt.toStringAsFixed(2)}',
                      icon: Icons.money_off,
                      color: Colors.red,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CashSettlementScreen(supplier: supplier),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Inside SupplierDetailScreen build method, inside the Card or AppBar actions
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SupplierHistoryScreen(
                        supplierId: supplier.id!, 
                        supplierName: supplier.name
                      ),
                    ),
                  );
                },
                child: const Text(
                  'View Transaction History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDebtCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 4,
        child: Container(
          padding: const EdgeInsets.all(16.0),
          height: 120,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}