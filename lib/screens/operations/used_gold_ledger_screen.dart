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
        title: const Text('730 Pool Ledger'),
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
                  'Available In-Store',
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
                    child: Text(
                      'No used gold records found.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: ledger.length,
                    itemBuilder: (context, index) {
                      final item = ledger[index];
                      final isInStore = item.status == AppConstants.usedStatusInStore;

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        elevation: 2,
                        child: ListTile(
                          // Icon based on status
                          leading: CircleAvatar(
                            backgroundColor: isInStore ? Colors.teal : Colors.grey,
                            child: Icon(
                              isInStore ? Icons.inventory_2 : Icons.local_shipping,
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
                              Text('Weight: ${item.weight} g'),
                              Text('Value: DA ${item.totalCashPaid.toStringAsFixed(2)}'),
                              Text(
                                'Date: ${DateTime.now().toString().split(' ')[0]}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                          
                          // Status Toggle Button
                          trailing: IconButton(
                            icon: Icon(
                              isInStore ? Icons.upload : Icons.undo,
                              color: isInStore ? Colors.orange : Colors.grey,
                            ),
                            tooltip: isInStore ? 'Mark as Sent to Supplier' : 'Mark as In-Store',
                            onPressed: () {
                              _showStatusConfirmation(context, ref, item, isInStore);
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

  void _showStatusConfirmation(
    BuildContext context,
    WidgetRef ref,
    UsedGoldPurchaseModel item,
    bool currentIsInStore,
  ) {
    final newStatus = currentIsInStore
        ? AppConstants.usedStatusSentToSupplier
        : AppConstants.usedStatusInStore;
    
    final actionText = currentIsInStore ? 'SEND' : 'RETURN';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Status'),
        content: Text('Are you sure you want to change the status of this item to "$newStatus"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx); // Close dialog
              
              // Update status via Provider
              await ref.read(settlementProvider.notifier).updateUsedGoldStatus(
                    item.id!,
                    newStatus,
                  );
              
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Status updated to $newStatus')),
                );
              }
            },
            child: Text(actionText),
          ),
        ],
      ),
    );
  }
}