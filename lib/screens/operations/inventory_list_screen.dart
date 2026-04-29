import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/product_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/db_constants.dart';

class InventoryListScreen extends StatefulWidget {
  const InventoryListScreen({super.key});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  late Future<List<ProductModel>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = _fetchProducts();
  }

  // Helper to fetch ALL products
  Future<List<ProductModel>> _fetchProducts() async {
    final db = await DatabaseHelper().database;
    final List<Map<String, dynamic>> maps = await db.query(
      DbConstants.tableProducts,
      orderBy: '${DbConstants.colProductId} DESC',
    );
    return maps.map((map) => ProductModel.fromMap(map)).toList();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case AppConstants.statusAvailable:
        return Colors.green;
      case AppConstants.statusSold:
        return Colors.red;
      case AppConstants.statusMultiPayment:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _refreshList() {
    setState(() {
      _productsFuture = _fetchProducts();
    });
  }

  // --- NEW: Edit Product Method ---
  Future<void> _editProduct(ProductModel product) async {
    final nameController = TextEditingController(text: product.name);
    final weightController = TextEditingController(text: product.weight.toString());
    final costController = TextEditingController(text: product.manfCost.toString());
    
    String tempKarat = product.karat.toString();
    String tempStatus = product.status;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Edit Product'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Product Name'),
                  ),
                  TextField(
                    controller: weightController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Weight (g)'),
                  ),
                  DropdownButtonFormField<String>(
                    value: tempKarat,
                    decoration: const InputDecoration(labelText: 'Karat'),
                    items: AppConstants.newGoldAllowedKarats.map((k) {
                      return DropdownMenuItem(value: k.toString(), child: Text('$k'));
                    }).toList(),
                    onChanged: (v) => setDialogState(() => tempKarat = v!),
                  ),
                  TextField(
                    controller: costController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Manf. Cost'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: tempStatus,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: AppConstants.allProductStatuses.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s));
                    }).toList(),
                    onChanged: (v) => setDialogState(() => tempStatus = v!),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Update Logic
                  final updatedProduct = product.copyWith(
                    name: nameController.text.trim(),
                    weight: double.tryParse(weightController.text) ?? 0.0,
                    karat: int.tryParse(tempKarat) ?? 750,
                    manfCost: double.tryParse(costController.text) ?? 0.0,
                    status: tempStatus,
                  );

                  await DatabaseHelper().updateProduct(updatedProduct);
                  
                  if (mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Product updated!')),
                    );
                    _refreshList(); // Refresh UI
                  }
                },
                child: const Text('SAVE'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshList,
          )
        ],
      ),
      body: FutureBuilder<List<ProductModel>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Inventory is empty.',
                style: TextStyle(color: Colors.grey, fontSize: 18),
              ),
            );
          }

          final products = snapshot.data!;

          return ListView.separated(
            itemCount: products.length,
            separatorBuilder: (ctx, index) => const Divider(),
            itemBuilder: (context, index) {
              final product = products[index];
              final statusColor = _getStatusColor(product.status);

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: statusColor.withOpacity(0.1),
                  child: Icon(Icons.diamond, color: statusColor),
                ),
                title: Text(
                  product.name.isEmpty ? 'Product #${product.id}' : product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${product.weight}g - ${product.karat}k\nCost: DA ${product.manfCost.toStringAsFixed(2)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Chip(
                      label: Text(
                        product.status,
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: statusColor.withOpacity(0.15),
                      labelStyle: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                    ),
                    // NEW: Edit Button
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _editProduct(product),
                    ),
                  ],
                ),
                isThreeLine: true,
              );
            },
          );
        },
      ),
    );
  }
}