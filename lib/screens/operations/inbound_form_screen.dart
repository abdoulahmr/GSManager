import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/supplier_model.dart';
import '../../providers/supplier_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../models/inbound_model.dart';
import '../../models/product_model.dart';

class InboundFormScreen extends ConsumerStatefulWidget {
  const InboundFormScreen({super.key});

  @override
  ConsumerState<InboundFormScreen> createState() => _InboundFormScreenState();
}

class _InboundFormScreenState extends ConsumerState<InboundFormScreen> {
  final _formKey = GlobalKey<FormState>();
  SupplierModel? _selectedSupplier;

  // Removed _manfBillController as we are calculating it automatically

  // Temporary list to hold product data before saving
  // Each map represents a product: {'name': ..., 'weight': ..., 'karat': ..., 'cost': ...}
  final List<Map<String, dynamic>> _tempProducts = [];

  @override
  void dispose() {
    // _manfBillController.dispose(); // No longer needed
    super.dispose();
  }

  // --- Helper to Get Calculated Total ---
  double get _calculatedTotalManfCost {
    double total = 0.0;
    for (var product in _tempProducts) {
      total += double.tryParse(product['cost'].toString()) ?? 0.0;
    }
    return total;
  }

  // --- Helper to Add a Product ---
  void _addProduct() {
    setState(() {
      _tempProducts.add({
        'name': '',
        'weight': '',
        'karat': AppConstants.newGoldAllowedKarats.first, // Default to 750
        'cost': '',
      });
    });
  }

  // --- Helper to Remove a Product ---
  void _removeProduct(int index) {
    setState(() {
      _tempProducts.removeAt(index);
    });
  }

  // --- Helper to Update Product Field ---
  void _updateProductField(int index, String field, dynamic value) {
    setState(() {
      _tempProducts[index][field] = value;
    });
  }

  // --- Save Logic ---
  Future<void> _saveInbound() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedSupplier == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a supplier')),
        );
        return;
      }
      if (_tempProducts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one product')),
        );
        return;
      }

      // Use the calculated total instead of controller text
      final totalManfBill = _calculatedTotalManfCost; 
      final inboundDate = DateTime.now().toIso8601String().split('T')[0];

      // Convert temp map list to ProductModel list
      final products = _tempProducts.map((p) {
        return ProductModel(
          name: p['name'],
          weight: double.tryParse(p['weight']) ?? 0.0,
          karat: p['karat'],
          manfCost: double.tryParse(p['cost']) ?? 0.0,
          status: AppConstants.statusAvailable,
          inboundId: 0, // Will be set by DB Helper
        );
      }).toList();

      final inbound = InboundModel(
        supplierId: _selectedSupplier!.id!,
        date: inboundDate,
        totalManfBill: totalManfBill,
      );

      // Call Provider
      try {
        await ref.read(inventoryProvider.notifier).createNewInbound(inbound, products);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Inbound created successfully!')),
          );
          Navigator.pop(context); // Go back to Operations menu
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving inbound: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = ref.watch(supplierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Inbound Shipment'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- Section 1: General Info ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Shipment Details',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    
                    // Supplier Dropdown
                    DropdownButtonFormField<SupplierModel>(
                      decoration: const InputDecoration(
                        labelText: 'Select Supplier',
                        prefixIcon: Icon(Icons.business),
                      ),
                      value: _selectedSupplier,
                      items: suppliers.map((supplier) {
                        return DropdownMenuItem(
                          value: supplier,
                          child: Text(supplier.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedSupplier = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Total Manufacturing Bill (Auto Calculated Display)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calculate, color: Colors.blue),
                          const SizedBox(width: 10),
                          const Text(
                            'Total Manufacturing Bill: ',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'DA ${_calculatedTotalManfCost.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 20, 
                              fontWeight: FontWeight.bold, 
                              color: Colors.blue
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // --- Section 2: Products List ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Products in Shipment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Product'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (_tempProducts.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text(
                    'No products added yet.\nTotal bill will calculate automatically.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _tempProducts.length,
                itemBuilder: (context, index) {
                  return _buildProductCard(index);
                },
              ),

            const SizedBox(height: 24),
            
            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _saveInbound,
                child: const Text(
                  'SAVE INBOUND',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Widget for Individual Product Input Card ---
  Widget _buildProductCard(int index) {
    final product = _tempProducts[index];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Product #${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _removeProduct(index),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: product['name'],
              decoration: const InputDecoration(labelText: 'Product Name', isDense: true),
              onChanged: (value) => _updateProductField(index, 'name', value),
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: product['weight'],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Weight (g)', isDense: true),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                    onChanged: (value) => _updateProductField(index, 'weight', value),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: product['karat'],
                    decoration: const InputDecoration(labelText: 'Karat', isDense: true),
                    items: AppConstants.newGoldAllowedKarats.map((k) {
                      return DropdownMenuItem(value: k, child: Text('$k'));
                    }).toList(),
                    onChanged: (value) => _updateProductField(index, 'karat', value),
                  ),
                ),
              ],
            ),
            TextFormField(
              initialValue: product['cost'],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Manf. Cost', isDense: true, suffixText: 'DA'),
              validator: (v) => v!.isEmpty ? 'Required' : null,
              onChanged: (value) => _updateProductField(index, 'cost', value),
            ),
          ],
        ),
      ),
    );
  }
}