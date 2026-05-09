import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/product_model.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/price_provider.dart';
import '../../providers/sales_provider.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final _formKey = GlobalKey<FormState>();

  // Customer Details
  final _custNameController = TextEditingController();
  final _custPhoneController = TextEditingController();

  // Product & Pricing
  ProductModel? _selectedProduct;
  final _pricePerGramController = TextEditingController();
  
  // CHANGED: Use Category Name (String) instead of Karat (int) for UI
  String? _selectedCategoryName; 

  // --- Gold Categories Map (Label -> Karat) ---
  static const Map<String, int> _goldCategories = {
    'Local (705)': 705,
    'Local plus (705)': 705,
    'Massif (705)': 705,
    'Local super (750)': 750,
    'Luxe (750)': 750,
    'Talian (750)': 750,
    'INOVA (750)': 750,
  };

  // Payment
  final _amountPaidController = TextEditingController();

  @override
  void dispose() {
    _custNameController.dispose();
    _custPhoneController.dispose();
    _pricePerGramController.dispose();
    _amountPaidController.dispose();
    super.dispose();
  }

  // --- Calculations ---
  double get _totalAmount {
    if (_selectedProduct == null || _pricePerGramController.text.isEmpty) return 0.0;
    return _selectedProduct!.weight * (double.tryParse(_pricePerGramController.text) ?? 0.0);
  }

  double get _amountPaid {
    return double.tryParse(_amountPaidController.text) ?? 0.0;
  }

  double get _balance {
    return _totalAmount - _amountPaid;
  }

  // --- Auto-fill Price ---
  void _autoFillPrice() {
    if (_selectedCategoryName == null) return;
    
    // Resolve Logic: Map Category Name to Karat Integer
    int targetKarat = _goldCategories[_selectedCategoryName] ?? 750;
    
    ref.read(priceProvider.notifier).getLatestPriceForKarat(targetKarat).then((price) {
      if (price != null && mounted) {
        _pricePerGramController.text = price.toStringAsFixed(0);
      }
    });
  }
  
  // Refresh price if product changes
  void _onProductChanged(ProductModel product) {
    setState(() {
      _selectedProduct = product;
    });
    // Auto-fetch price based on new product's karat mapped back to category
    if (product != null) {
       // Determine category name from product karat
       // Logic: Find key where value == product.karat
       final entry = _goldCategories.entries.firstWhere(
         (e) => e.value == product.karat,
         orElse: () => MapEntry('Unknown', product.karat),
       );
       setState(() {
         _selectedCategoryName = entry.key;
       });
       _autoFillPrice();
    }
  }

  @override
  void initState() {
    super.initState();
    // Initial auto-fill for default karat
    Future.microtask(() => _autoFillPrice());
  }

  // --- NEW: Show Searchable Product List Dialog ---
  Future<void> _showProductSearchDialog() async {
    final availableProducts = ref.read(inventoryProvider);
    
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final searchController = TextEditingController();
          List<ProductModel> filteredList = availableProducts;

          // Filter State
          String? selectedFilterCategory; // "Local", "Luxe", etc.
          
          // Function to apply filters
          void _applyFilters() {
            setDialogState(() {
              String query = searchController.text.toLowerCase();
              
              filteredList = availableProducts.where((product) {
                // 1. Check Name/Weight match
                bool matchesQuery = false;
                final name = product.name.toLowerCase();
                final weight = product.weight.toString();
                if (query.isEmpty || name.contains(query) || weight.contains(query)) {
                  matchesQuery = true;
                }

                // 2. Check Category Match
                bool matchesCategory = false;
                if (selectedFilterCategory == null) {
                  matchesCategory = true; // No filter applied
                } else {
                  // Check if product karat matches the selected category's karat
                  int requiredKarat = _goldCategories[selectedFilterCategory]!;
                  if (product.karat == requiredKarat) {
                    matchesCategory = true;
                  }
                }

                return matchesQuery && matchesCategory;
              }).toList();
            });
          }

          return AlertDialog(
            title: const Text('Select Product'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // --- Category Filter ---
                  DropdownButtonFormField<String>(
                    value: selectedFilterCategory,
                    decoration: const InputDecoration(
                      labelText: 'Filter by Category',
                      prefixIcon: Icon(Icons.filter_list),
                    ),
                    items: _goldCategories.keys.map((String category) {
                      return DropdownMenuItem(value: category, child: Text(category));
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedFilterCategory = value;
                      });
                      _applyFilters();
                    },
                  ),
                  const SizedBox(height: 10),

                  // Search Bar
                  TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      labelText: 'Search by Name or Weight...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (query) {
                      setDialogState(() {
                        if (query.isEmpty) {
                          filteredList = availableProducts;
                        } else {
                          filteredList = availableProducts.where((product) {
                            final name = product.name.toLowerCase();
                            final weight = product.weight.toString();
                            return name.contains(query.toLowerCase()) || weight.contains(query);
                          }).toList();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  
                  // Filtered List
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filteredList.length,
                      itemBuilder: (context, index) {
                        final product = filteredList[index];
                        return ListTile(
                          leading: const Icon(Icons.diamond),
                          title: Text(product.name.isEmpty ? 'Product #${product.id}' : product.name),
                          subtitle: Text('${product.weight}g - ${product.karat}k'),
                          onTap: () {
                            _onProductChanged(product);
                            Navigator.pop(ctx); // Close dialog
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('CANCEL'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _submitSale() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedProduct == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a product')),
        );
        return;
      }

      // --- VALIDATION: Check if Paid exceeds Total ---
      if (_amountPaid > _totalAmount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment (\$${_amountPaid.toStringAsFixed(2)}) cannot exceed Total Price (\$${_totalAmount.toStringAsFixed(2)})'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final success = await ref.read(salesProvider.notifier).processStandardSale(
            product: _selectedProduct!,
            customerName: _custNameController.text.trim(),
            customerPhone: _custPhoneController.text.trim(),
            goldPriceAtSale: double.tryParse(_pricePerGramController.text) ?? 0.0,
            totalAmount: _totalAmount,
            amountPaid: _amountPaid,
          );

      if (mounted) {
        if (success) {
          // Refresh Inventory so sold item disappears from list
          ref.read(inventoryProvider.notifier).refresh();

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sale completed successfully!')),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error processing sale.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // We read provider for list but don't watch it for full rebuild unless necessary
    // to prevent UI jitter while typing in other fields.
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sell Gold'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- Section 1: Customer Info ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Details',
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

            // --- Section 2: Product Selection ---
            Card(
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shopping_bag, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Product Selection',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // CHANGED: Dropdown to Select Category (Logic helper)
                    DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: 'Select Product',
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                        // Add a hint if null
                        hintText: _selectedProduct == null ? 'Tap to Search' : '',
                      ),
                      value: _selectedCategoryName,
                      items: _goldCategories.keys.map((String category) {
                        return DropdownMenuItem(value: category, child: Text(category));
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedCategoryName = val;
                        });
                        // Clear selected product when category changes
                        _selectedProduct = null; 
                      },
                    ),
                    const SizedBox(height: 12),

                    // Price Input
                    TextFormField(
                      controller: _pricePerGramController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Price per Gram',
                        border: OutlineInputBorder(),
                        suffixText: '\$',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // --- Section 3: Financial Summary ---
            Card(
              elevation: 4,
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Text('Financials',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    
                    _buildRow('Total Amount', _totalAmount, isBold: true),
                    const Divider(),
                    
                    TextFormField(
                      controller: _amountPaidController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount Paid',
                        border: OutlineInputBorder(),
                        prefixText: '\$',
                      ),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 8),

                    _buildRow('Remaining Balance', _balance, 
                        color: _balance <= 0.01 ? Colors.green : Colors.red),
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
              onPressed: _submitSale,
              child: const Text(
                'COMPLETE SALE',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, double value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '\$${value.toStringAsFixed(2)}',
            style: TextStyle(
              color: color ?? Colors.black,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 18 : 16,
            ),
          ),
        ],
      ),
    );
  }
}