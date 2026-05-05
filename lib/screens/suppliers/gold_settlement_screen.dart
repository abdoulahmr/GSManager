import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/supplier_model.dart';
import '../../providers/settlement_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../utils/calculations.dart';

class GoldSettlementScreen extends ConsumerStatefulWidget {
  final SupplierModel supplier;

  const GoldSettlementScreen({super.key, required this.supplier});

  @override
  ConsumerState<GoldSettlementScreen> createState() => _GoldSettlementScreenState();
}

class _GoldSettlementScreenState extends ConsumerState<GoldSettlementScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _rawWeightController = TextEditingController();
  
  int _targetKarat = 750; // Default to 750
  double _calculatedCreditedWeight = 0.0; // Auto-calculated

  @override
  void dispose() {
    _rawWeightController.dispose();
    super.dispose();
  }

  // --- Auto Calculation Logic ---
  void _calculateCreditedWeight() {
    final rawWeight = double.tryParse(_rawWeightController.text) ?? 0.0;
    setState(() {
      _calculatedCreditedWeight = Calculations.convert730ToTarget(rawWeight, _targetKarat);
    });
  }

  Future<void> _submitSettlement() async {
    if (_formKey.currentState!.validate()) {
      final rawWeight = double.tryParse(_rawWeightController.text) ?? 0.0;

      // Validate calculated weight is greater than 0
      if (rawWeight <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Weight must be greater than 0')),
        );
        return;
      }

      final success = await ref.read(settlementProvider.notifier).payGoldDebt(
            supplierId: widget.supplier.id!,
            rawWeightSent: rawWeight,
            supplierCreditedWeight: _calculatedCreditedWeight, // FIXED: Matched provider name
            targetKarat: _targetKarat,
          );

      if (mounted) {
        if (success) {
          // Refresh dashboard and settlement provider
          ref.read(dashboardProvider.notifier).refresh();
          
          // FIXED: Changed refreshLedger to refresh
          ref.read(settlementProvider.notifier).refresh();
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Recorded: $rawWeight g Sent -> ${_calculatedCreditedWeight.toStringAsFixed(2)} g Credited')),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error recording settlement.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch dashboard to show available 730 pool as a reference
    final dashboardData = ref.watch(dashboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay Gold Debt'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- Header Info ---
            Card(
              color: Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paying: ${widget.supplier.name}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.inventory_2, size: 20, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text(
                          'Current 730 Pool: ${dashboardData.available730Pool.toStringAsFixed(3)} g',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // --- Inputs ---
            const Text('Transaction Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),

            // Target Karat Dropdown
            DropdownButtonFormField<int>(
              value: _targetKarat,
              decoration: const InputDecoration(
                labelText: 'Target Debt Karat',
                border: OutlineInputBorder(),
                helperText: 'Select which debt karat you are clearing',
              ),
              items: AppConstants.newGoldAllowedKarats.map((karat) {
                return DropdownMenuItem<int>(
                  value: karat,
                  child: Text('$karat karat'),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _targetKarat = value!;
                  _calculateCreditedWeight(); // Recalculate
                });
              },
            ),
            const SizedBox(height: 16),

            // Raw Weight Sent (Physical 730)
            TextFormField(
              controller: _rawWeightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Raw Weight Sent (730k)',
                border: OutlineInputBorder(),
                suffixText: 'g',
                prefixIcon: Icon(Icons.send_to_mobile),
              ),
              validator: (v) => v!.isEmpty ? 'Required' : null,
              onChanged: (value) => _calculateCreditedWeight(), // Recalculate on typing
            ),
            const SizedBox(height: 16),

            // Auto-Calculated Result (Read Only)
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Credited Weight (Auto-Calculated)',
                    style: TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_calculatedCreditedWeight.toStringAsFixed(3)} g',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  Text(
                    'Will reduce ${_targetKarat}k debt by this amount',
                    style: const TextStyle(fontSize: 12, color: Colors.green),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _submitSettlement,
              child: const Text(
                'RECORD SETTLEMENT',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}