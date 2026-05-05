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

  // --- Helper to Sort Logs (Unpaid First) ---
  List<Map<String, dynamic>> _sortLogs(List<Map<String, dynamic>> logs) {
    final paid = <Map<String, dynamic>>[];
    final unpaid = <Map<String, dynamic>>[];

    for (var log in logs) {
      final balance = (log[DbConstants.colBalance] as num?)?.toDouble() ?? 0.0;
      // Using a small threshold for floating point comparison
      if (balance > 0.01) {
        unpaid.add(log);
      } else {
        paid.add(log);
      }
    }
    
    // Return Unpaid first, then Paid
    return [...unpaid, ...paid];
  }

  // --- Refund Logic (Existing) ---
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

  // --- NEW: Add Payment Logic ---
  Future<void> _showPaymentDialog(Map<String, dynamic> log) async {
    final _formKey = GlobalKey<FormState>();
    final _paymentController = TextEditingController();
    final double currentBalance = (log[DbConstants.colBalance] as num?)?.toDouble() ?? 0.0;
    final double weight = (log['prodWeight'] as num?)?.toDouble() ?? 0.0;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add Payment'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sale Summary
                  Text('Customer: ${log[DbConstants.colCustomerName]}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Product Weight: ${weight.toStringAsFixed(2)} g', style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  
                  // Current Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('DA ${(log[DbConstants.colTotalAmount] as double).toStringAsFixed(2)}'),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Paid:', style: TextStyle(color: Colors.red)),
                      Text('DA ${(log[DbConstants.colAmountPaid] as double).toStringAsFixed(2)}'),
                    ],
                  ),
                  const Divider(height: 20),
                  
                  // Outstanding Balance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Remaining Balance:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        'DA ${currentBalance.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Payment Form
                  Form(
                    key: _formKey,
                    child: TextFormField(
                      controller: _paymentController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Payment Amount',
                        border: const OutlineInputBorder(),
                        prefixText: 'DA ',
                        helperText: 'Enter amount to pay (Max: DA ${currentBalance.toStringAsFixed(2)})',
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        final val = double.tryParse(v);
                        if (val == null) return 'Invalid number';
                        if (val > currentBalance + 0.01) return 'Cannot exceed balance';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final amount = double.tryParse(_paymentController.text) ?? 0.0;
                    
                    await DatabaseHelper().updateSalePayment(
                      log[DbConstants.colSaleId],
                      amount,
                    );
                    
                    if (ctx.mounted) {
                      Navigator.pop(ctx, true);
                    }
                  }
                },
                child: const Text('CONFIRM PAYMENT'),
              ),
            ],
          );
        },
      ),
    );

    if (result == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment Recorded!')),
        );
        _refresh();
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

          // SORT LOGS: Unpaid First
          final sortedLogs = _sortLogs(snapshot.data!);

          return ListView.separated(
            padding: const EdgeInsets.all(8.0),
            itemCount: sortedLogs.length,
            separatorBuilder: (ctx, index) {
              // Check if this item is the last unpaid item (to draw separator)
              // Logic: We loop through sorted list. If next item is Paid, draw separator.
              // Simplification: We iterate list, check logic in itemBuilder or use custom separator logic.
              // Here we use standard separated, but we can style specific dividers.
              return const Divider(height: 1);
            },
            itemBuilder: (context, index) {
              final log = sortedLogs[index];
              
              // Check Logic: Unpaid vs Paid (for visual separator)
              final bool isUnpaid = (log[DbConstants.colBalance] as double) > 0.01;
              final bool nextIsPaid = (index < sortedLogs.length - 1) 
                  ? (sortedLogs[index + 1][DbConstants.colBalance] as double) <= 0.01 
                  : true;

              // If this is unpaid and the next is paid (or this is last), draw special separator
              // Actually, simpler to just check previous index in build loop, but separatedBuilder is cleaner.
              // We will handle separator logic inside the Tile for cleaner code or use a custom widget between items.
              // Let's stick to visual indicator on the card.

              final int saleId = log[DbConstants.colSaleId];
              final int? productId = log[DbConstants.colProductId];
              final String customerName = log[DbConstants.colCustomerName];
              
              final double totalAmount = log[DbConstants.colTotalAmount] as double;
              final double amountPaid = log[DbConstants.colAmountPaid] as double;
              final double balance = log[DbConstants.colBalance] as double;
              
              final String status = balance <= 0.01 ? "PAID" : "BALANCE DUE";
              final Color statusColor = balance <= 0.01 ? Colors.green : Colors.redAccent;

              // Container for Unpaid items to highlight them
              Widget cardContent = Card(
                elevation: isUnpaid ? 4 : 1,
                color: isUnpaid ? Colors.red[50] : null, // Subtle red tint for unpaid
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
                    log[DbConstants.colSaleDate],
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
                          
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildInfoColumn('Total', 'DA ${totalAmount.toStringAsFixed(2)}'),
                              _buildInfoColumn('Paid', 'DA ${amountPaid.toStringAsFixed(2)}'),
                              _buildInfoColumn('Balance', 'DA ${balance.toStringAsFixed(2)}', color: statusColor),
                            ],
                          ),
                          
                          const SizedBox(height: 8),
                          Text(
                            'Gold Rate at Sale: DA ${(log[DbConstants.colGoldPriceAtSale] as num?)?.toStringAsFixed(2) ?? '0.0'}/g',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          
                          const SizedBox(height: 16),

                          // --- ACTION BUTTONS ---
                          if (isUnpaid && productId != null)
                            // Payment Button for Unpaid
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.payments, size: 20),
                                label: const Text('ADD PAYMENT'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                ),
                                onPressed: () => _showPaymentDialog(log),
                              ),
                            )
                          else if (productId != null)
                            // Refund Button for Paid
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

              // --- Separator Logic ---
              if (isUnpaid && !nextIsPaid) {
                return Column(
                  children: [
                    cardContent,
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Center(
                        child: Chip(
                          label: const Text('PAID HISTORY (Below)'),
                          backgroundColor: Colors.grey[200],
                        ),
                      ),
                    )
                  ],
                );
              }

              return cardContent;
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