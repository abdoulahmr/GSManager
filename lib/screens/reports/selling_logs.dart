import 'package:flutter/material.dart';
import '../../core/constants/db_constants.dart';
import '../../database/database_helper.dart';

class SellingLogsScreen extends StatefulWidget {
  const SellingLogsScreen({super.key});

  @override
  State<SellingLogsScreen> createState() => _SellingLogsScreenState();
}

class _SellingLogsScreenState extends State<SellingLogsScreen> {
  late Future<List<Map<String, dynamic>>> _logsFuture;

  @override
  void initState() {
    super.initState();
    _logsFuture = _fetchLogs();
  }

  Future<List<Map<String, dynamic>>> _fetchLogs() async {
    return await DatabaseHelper().getSalesLogsWithProducts();
  }

  void _refresh() {
    setState(() {
      _logsFuture = _fetchLogs();
    });
  }

  // --- Refund Logic ---
  Future<void> _processRefund(int saleId, int productId, String customerName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Refund'),
        content: Text('Refund sale for $customerName?\n\nThe product will be returned to Available inventory and this transaction will be removed from history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('REFUND', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await DatabaseHelper().refundSale(saleId, productId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sale Refunded Successfully!')),
          );
          _refresh();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error refunding: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Selling Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          )
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _logsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'No sales recorded yet.',
                  style: TextStyle(color: Colors.grey, fontSize: 18),
                ),
              ),
            );
          }

          final logs = snapshot.data!;

          return ListView.separated(
            padding: const EdgeInsets.all(8.0),
            itemCount: logs.length,
            separatorBuilder: (ctx, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final log = logs[index];

              // SAFE CASTING: Use 'as int?' to handle potential nulls gracefully
              final int? saleId = log[DbConstants.colSaleId] as int?;
              final int? productId = log[DbConstants.colProductId] as int?;
              final String customerName = log[DbConstants.colCustomerName] ?? 'Unknown';
              
              // If IDs are null, show error tile and return
              if (saleId == null || productId == null) {
                return const ListTile(
                  title: Text('Data Error: Missing ID'),
                  subtitle: Text('This record cannot be refunded due to missing data.'),
                );
              }

              final double totalAmount = (log[DbConstants.colTotalAmount] as num?)?.toDouble() ?? 0.0;
              final double amountPaid = (log[DbConstants.colAmountPaid] as num?)?.toDouble() ?? 0.0;
              final double balance = (log[DbConstants.colBalance] as num?)?.toDouble() ?? 0.0;
              
              final String status = balance <= 0.01 ? "PAID" : "BALANCE DUE";
              final Color statusColor = balance <= 0.01 ? Colors.green : Colors.redAccent;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue[50],
                    child: const Icon(Icons.receipt_long, color: Colors.blue),
                  ),
                  title: Text(
                    customerName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    log[DbConstants.colSaleDate] ?? 'Unknown Date',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  trailing: Chip(
                    label: Text(status),
                    backgroundColor: statusColor.withOpacity(0.1),
                    labelStyle: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product Details
                          Row(
                            children: [
                              const Icon(Icons.diamond, size: 16, color: Colors.amber),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${log['prodName'] ?? 'Unknown Product'} (${log['prodWeight']}g - ${log['prodKarat']}k)',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          // Financials Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildInfoColumn('Total', 'DA ${totalAmount.toStringAsFixed(2)}'),
                              _buildInfoColumn('Paid', 'DA ${amountPaid.toStringAsFixed(2)}'),
                              _buildInfoColumn('Balance', 'DA ${balance.toStringAsFixed(2)}', color: statusColor),
                            ],
                          ),
                          
                          // Price context
                          const SizedBox(height: 8),
                          Text(
                            'Gold Rate at Sale: DA ${(log[DbConstants.colGoldPriceAtSale] as num?)?.toStringAsFixed(2) ?? '0.0'}/g',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          
                          const SizedBox(height: 16),

                          // --- Refund Button ---
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.keyboard_return, size: 20),
                              label: const Text('REFUND SALE'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                              ),
                              onPressed: () => _processRefund(saleId, productId, customerName),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          value,
          style: TextStyle(
            fontSize: 16, 
            fontWeight: FontWeight.bold,
            color: color ?? Colors.black
          ),
        ),
      ],
    );
  }
}