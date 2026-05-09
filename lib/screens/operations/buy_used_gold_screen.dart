import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/sales_provider.dart';
import '../../providers/settlement_provider.dart';
import '../../providers/price_provider.dart';

class BuyUsedGoldScreen extends ConsumerStatefulWidget {
  const BuyUsedGoldScreen({super.key});

  @override
  ConsumerState<BuyUsedGoldScreen> createState() => _BuyUsedGoldScreenState();
}

class _BuyUsedGoldScreenState extends ConsumerState<BuyUsedGoldScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _sellerNameController = TextEditingController();
  final _sellerPhoneController = TextEditingController();
  final _weightController = TextEditingController();
  final _pricePerGramController = TextEditingController();

  double _totalPayable = 0.0;

  @override
  void dispose() {
    _sellerNameController.dispose();
    _sellerPhoneController.dispose();
    _weightController.dispose();
    _pricePerGramController.dispose();
    super.dispose();
  }

  // --- Calculate Total ---
  void _calculateTotal() {
    final weight = double.tryParse(_weightController.text) ?? 0.0;
    final price = double.tryParse(_pricePerGramController.text) ?? 0.0;
    setState(() {
      _totalPayable = weight * price;
    });
  }

  // --- Auto-fill Price ---
  void _autoFillPrice() {
    ref.read(priceProvider.notifier).getLatestPriceForKarat(730).then((price) {
      if (price != null && mounted) {
        _pricePerGramController.text = price.toStringAsFixed(0);
        _calculateTotal();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _autoFillPrice());
  }

  Future<void> _submitPurchase() async {
    if (_formKey.currentState!.validate()) {
      final weight = double.tryParse(_weightController.text) ?? 0.0;
      final price = double.tryParse(_pricePerGramController.text) ?? 0.0;

      // Call Provider
      final success = await ref.read(salesProvider.notifier).buyUsedGoldOnly(
            sellerName: _sellerNameController.text.trim(),
            weight: weight,
            price730: price,
            totalCashPaid: _totalPayable,
          );

      if (mounted) {
        if (success) {
          // --- ADDED: Refresh 730 Pool immediately ---
          ref.read(settlementProvider.notifier).refresh();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم شراؤها ${weight.toStringAsFixed(2)}g من الذهب بنجاح!')),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('خطأ في شراء الذهب.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('شراء الذهب المستعمل'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            onPressed: _autoFillPrice,
            tooltip: 'تحديث السعر',
          )
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- Seller Info ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تفاصيل البائع',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _sellerNameController,
                      decoration: const InputDecoration(
                        labelText: 'الاسم',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _sellerPhoneController,
                      decoration: const InputDecoration(
                        labelText: 'الهاتف (اختياري)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // --- Gold Details ---
            Card(
              color: Colors.deepPurple[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.monetization_on, color: Colors.deepPurple),
                        SizedBox(width: 8),
                        Text('تقييم الذهب (730k)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // Weight Input
                    TextFormField(
                      controller: _weightController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'الوزن',
                        border: OutlineInputBorder(),
                        suffixText: 'g',
                        helperText: 'أدخل وزن الذهب 730k',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onChanged: (_) => _calculateTotal(),
                    ),
                    const SizedBox(height: 12),

                    // Price Input
                    TextFormField(
                      controller: _pricePerGramController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'السعر لكل غرام',
                        border: OutlineInputBorder(),
                        suffixText: '\$',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onChanged: (_) => _calculateTotal(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // --- Total ---
            Card(
              elevation: 4,
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Text('ملخص', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('المجموع المطلوب:', style: TextStyle(fontSize: 18)),
                        Text(
                          '\$${_totalPayable.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Submit Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _submitPurchase,
              child: const Text(
                'إكمال الشراء',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}