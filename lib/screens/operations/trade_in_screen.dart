import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/product_model.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/price_provider.dart';
import '../../providers/sales_provider.dart';

class TradeInScreen extends ConsumerStatefulWidget {
  const TradeInScreen({super.key});

  @override
  ConsumerState<TradeInScreen> createState() => _TradeInScreenState();
}

class _TradeInScreenState extends ConsumerState<TradeInScreen> {
  final _formKey = GlobalKey<FormState>();

  // Customer Details
  final _custNameController = TextEditingController();
  final _custPhoneController = TextEditingController();

  // New Gold (Sale)
  ProductModel? _selectedProduct;
  final _newGoldPriceController = TextEditingController(); // Price per gram

  // Used Gold (Purchase)
  final _usedWeightController = TextEditingController();
  final _usedGoldPriceController = TextEditingController(); // Price per gram

  // Payments
  final _amountPaidController = TextEditingController();

  @override
  void dispose() {
    _custNameController.dispose();
    _custPhoneController.dispose();
    _newGoldPriceController.dispose();
    _usedWeightController.dispose();
    _usedGoldPriceController.dispose();
    _amountPaidController.dispose();
    super.dispose();
  }

  // --- Logic to Calculate Values ---
  double get _newGoldCost {
    if (_selectedProduct == null || _newGoldPriceController.text.isEmpty) return 0.0;
    return _selectedProduct!.weight * (double.tryParse(_newGoldPriceController.text) ?? 0.0);
  }

  double get _usedGoldValue {
    if (_usedWeightController.text.isEmpty || _usedGoldPriceController.text.isEmpty) return 0.0;
    return (double.tryParse(_usedWeightController.text) ?? 0.0) *
           (double.tryParse(_usedGoldPriceController.text) ?? 0.0);
  }

  double get _netTotalAmount {
    return _newGoldCost - _usedGoldValue;
  }

  double get _amountPaid {
    return double.tryParse(_amountPaidController.text) ?? 0.0;
  }

  // --- Auto-fill Prices from DB ---
  void _autoFillPrices() {
    // Get latest 750 price for new gold
    ref.read(priceProvider.notifier).getLatestPriceForKarat(750).then((price) {
      if (price != null && mounted) {
        _newGoldPriceController.text = price.toStringAsFixed(0);
      }
    });

    // Get latest 730 price for used gold
    ref.read(priceProvider.notifier).getLatestPriceForKarat(730).then((price) {
      if (price != null && mounted) {
        _usedGoldPriceController.text = price.toStringAsFixed(0);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Auto-fill prices when screen opens
    Future.microtask(() => _autoFillPrices());
  }

  Future<void> _submitTradeIn() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedProduct == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a New Gold Product')),
        );
        return;
      }

      // Call Provider
      final success = await ref.read(salesProvider.notifier).processTradeIn(
            newGoldProduct: _selectedProduct!,
            customerName: _custNameController.text.trim(),
            customerPhone: _custPhoneController.text.trim(),
            goldPriceForNewGold: double.tryParse(_newGoldPriceController.text) ?? 0.0,
            usedGoldWeight: double.tryParse(_usedWeightController.text) ?? 0.0,
            price730ForUsedGold: double.tryParse(_usedGoldPriceController.text) ?? 0.0,
            amountPaid: _amountPaid,
          );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Trade-in processed successfully!')),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error processing trade-in.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableProducts = ref.watch(inventoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trade-In'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            onPressed: _autoFillPrices, // Allow manual refresh of prices
            tooltip: 'Refresh Prices',
          )
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- Section 1: Customer ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Info',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _custNameController,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _custPhoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // --- Section 2: New Gold (What Customer Buys) ---
            Card(
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.shopping_bag, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Customer Takes (New Gold)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // Product Dropdown
                    DropdownButtonFormField<ProductModel>(
                      decoration: const InputDecoration(
                        labelText: 'Select Product',
                        border: OutlineInputBorder(),
                      ),
                      value: _selectedProduct,
                      items: availableProducts.map((product) {
                        return DropdownMenuItem(
                          value: product,
                          child: Text('${product.name} (${product.weight}g - ${product.karat}k)'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedProduct = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),

                    // Price Input
                    TextFormField(
                      controller: _newGoldPriceController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Price per Gram (New Gold)',
                        border: OutlineInputBorder(),
                        suffixText: 'DA',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ],
                ),
              ),
            ),
            
            // Display New Gold Cost
            _buildCostRow('New Gold Cost', _newGoldCost, Colors.green),

            const SizedBox(height: 16),

            // --- Section 3: Used Gold (What Customer Gives) ---
            Card(
              color: Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.recycling, color: Colors.orange),
                        SizedBox(width: 8),
                        Text('Customer Gives (Used Gold)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // Weight Input
                    TextFormField(
                      controller: _usedWeightController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Weight (730k)',
                        border: OutlineInputBorder(),
                        suffixText: 'g',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),

                    // Price Input
                    TextFormField(
                      controller: _usedGoldPriceController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Price per Gram (730k)',
                        border: OutlineInputBorder(),
                        suffixText: 'DA',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ],
                ),
              ),
            ),

            // Display Used Gold Value
            _buildCostRow('Used Gold Value', _usedGoldValue, Colors.orange),

            const Divider(height: 32, thickness: 2),

            // --- Section 4: Summary ---
            Card(
              elevation: 4,
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Text('Financial Summary',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    
                    _buildSummaryRow('New Gold Cost', _newGoldCost),
                    _buildSummaryRow('Less: Used Gold Value', _usedGoldValue),
                    const Divider(),
                    
                    // Net Amount
                    _buildSummaryRow(
                      'NET TOTAL', 
                      _netTotalAmount, 
                      isBold: true,
                      color: _netTotalAmount >= 0 ? Colors.red : Colors.green // Red = Customer Owes, Green = Store Owes
                    ),
                    
                    const SizedBox(height: 16),

                    // Actual Cash Paid Input
                    TextFormField(
                      controller: _amountPaidController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Actual Cash Paid by Customer',
                        border: OutlineInputBorder(),
                        prefixText: 'DA',
                        helperText: 'Enter 0 if settling with gold only',
                      ),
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
              onPressed: _submitTradeIn,
              child: const Text('PROCESS TRADE-IN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostRow(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(
            'DA ${value.toStringAsFixed(2)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            'DA ${value.toStringAsFixed(2)}',
            style: TextStyle(
              color: color ?? Colors.black,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}