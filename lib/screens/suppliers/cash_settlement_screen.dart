import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/supplier_model.dart';
import '../../models/inbound_model.dart';
import '../../database/database_helper.dart';
import '../../providers/settlement_provider.dart';
import '../../providers/dashboard_provider.dart';

class CashSettlementScreen extends ConsumerStatefulWidget {
  final SupplierModel supplier;

  const CashSettlementScreen({super.key, required this.supplier});

  @override
  ConsumerState<CashSettlementScreen> createState() => _CashSettlementScreenState();
}

class _CashSettlementScreenState extends ConsumerState<CashSettlementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  InboundModel? _selectedInbound;
  List<InboundModel> _supplierInbounds = [];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  // Fetch inbounds specific to this supplier
  Future<void> _fetchSupplierInbounds() async {
    final db = await DatabaseHelper().database;
    final List<Map<String, dynamic>> maps = await db.query(
      'inbounds',
      where: 'supplier_id = ?',
      whereArgs: [widget.supplier.id],
      orderBy: 'date DESC',
    );

    if (mounted) {
      setState(() {
        _supplierInbounds = maps.map((map) => InboundModel.fromMap(map)).toList();
        // Auto-select the first one if available
        if (_supplierInbounds.isNotEmpty) {
          _selectedInbound = _supplierInbounds.first;
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchSupplierInbounds();
  }

  Future<void> _submitPayment() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedInbound == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an invoice to pay against.')),
        );
        return;
      }

      final amount = double.tryParse(_amountController.text) ?? 0.0;

      if (amount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Amount must be greater than 0')),
        );
        return;
      }

      final success = await ref.read(settlementProvider.notifier).payCashDebt(
            supplierId: widget.supplier.id!,
            inboundId: _selectedInbound!.id!,
            amount: amount,
          );

      if (mounted) {
        if (success) {
          // Refresh providers
          ref.read(dashboardProvider.notifier).refresh();
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cash Payment Recorded!')),
          );
          Navigator.pop(context); // Go back to detail screen
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error recording payment.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay Cash Debt'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- Header Info ---
            Card(
              color: Colors.red[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.person, size: 30, color: Colors.red),
                    const SizedBox(width: 10),
                    Text(
                      'Paying: ${widget.supplier.name}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // --- Inbound Selection ---
            const Text('Select Invoice', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            
            if (_supplierInbounds.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(child: Text('No pending invoices found for this supplier.')),
                ),
              )
            else
              Card(
                child: DropdownButtonFormField<InboundModel>(
                  value: _selectedInbound,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Shipment / Invoice',
                  ),
                  items: _supplierInbounds.map((inbound) {
                    return DropdownMenuItem(
                      value: inbound,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Date: ${inbound.date}'),
                          Text(
                            'Bill: DA ${inbound.totalManfBill.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedInbound = value;
                    });
                  },
                ),
              ),

            const SizedBox(height: 24),

            // --- Payment Amount ---
            const Text('Payment Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Amount Paying',
                prefixText: 'DA ',
                helperText: 'Enter the amount you are handing over to the supplier',
              ),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),

            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _submitPayment,
              child: const Text(
                'RECORD PAYMENT',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}