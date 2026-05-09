import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/settlement_provider.dart';
import '../../models/used_gold_purchase_model.dart';
import '../../core/constants/app_constants.dart';

class UsedGoldLedgerScreen extends ConsumerWidget {
  const UsedGoldLedgerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledger = ref.watch(settlementProvider);

    // Calculate total In-Store weight locally for the header
    final totalInStore = ledger.fold<double>(
      0.0,
      (sum, item) => item.status == AppConstants.usedStatusInStore ? sum + item.weight : sum,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الذهب المستخدم'),
      ),
      body: Column(
        children: [
          // --- Summary Header ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20.0),
            color: Colors.teal[50],
            child: Column(
              children: [
                const Text(
                  'متاح في المخزن',
                  style: TextStyle(fontSize: 16, color: Colors.teal),
                ),
                const SizedBox(height: 5),
                Text(
                  '${totalInStore.toStringAsFixed(3)} g',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // --- List ---
          Expanded(
            child: ledger.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text(
                        'لم يتم العثور على أي ذهب مستعمل.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8.0),
                    itemCount: ledger.length,
                    itemBuilder: (context, index) {
                      final item = ledger[index];
                      final isInStore = item.status == AppConstants.usedStatusInStore;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        elevation: 2,
                        child: ListTile(
                          // Icon based on status
                          leading: CircleAvatar(
                            backgroundColor: isInStore ? Colors.teal : Colors.grey,
                            child: Icon(
                              isInStore ? Icons.inventory_2 : Icons.check_circle_outline,
                              color: Colors.white,
                            ),
                          ),
                          
                          // Details
                          title: Text(
                            item.sellerName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('الوزن: ${item.weight} g'),
                              Text('القيمة: دج ${item.totalCashPaid.toStringAsFixed(2)}'),

                            ],
                          ),
                          
                          // --- CHANGED: Delete Button ---
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            tooltip: 'إزالة من السجل',
                            onPressed: () {
                              _showDeleteConfirmation(context, ref, item);
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- CHANGED: Delete Confirmation ---
  void _showDeleteConfirmation(
    BuildContext context,
    WidgetRef ref,
    UsedGoldPurchaseModel item,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إزالة السجل'),
        content: Text('هل أنت متأكد أنك تريد حذف هذا السجل؟\n\nالوزن: ${item.weight}g\nالقيمة: دج ${item.totalCashPaid.toStringAsFixed(2)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('الغاء', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx); // Close dialog
              
              // Call Provider Delete Method
              await ref.read(settlementProvider.notifier).deleteUsedGold(item.id!);
              
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم حذف السجل بنجاح.')),
                );
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}