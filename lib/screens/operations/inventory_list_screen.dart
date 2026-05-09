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

  // Helper to fetch AVAILABLE products (Excluding Sold & Fully Paid Multi-Payment)
  Future<List<ProductModel>> _fetchProducts() async {
    final db = await DatabaseHelper().database;
    
    // 1. Get list of Product IDs that are fully paid off
    final fullyPaidIds = await DatabaseHelper().getFullyPaidProductIds();

    List<Map<String, dynamic>> maps;

    // 2. Construct Query
    if (fullyPaidIds.isEmpty) {
      // If no fully paid items, just exclude 'Sold'
      maps = await db.query(
        DbConstants.tableProducts,
        where: '${DbConstants.colProductStatus} != ?',
        whereArgs: [AppConstants.statusSold],
        orderBy: '${DbConstants.colProductId} DESC',
      );
    } else {
      // If there are fully paid items, exclude 'Sold' AND exclude those IDs
      // Construct placeholders for IN clause (?,?,?...)
      final placeholders = List.filled(fullyPaidIds.length, '?').join(',');
      
      maps = await db.rawQuery(
        '''
        SELECT * 
        FROM ${DbConstants.tableProducts}
        WHERE ${DbConstants.colProductStatus} != ? 
          AND ${DbConstants.colProductId} NOT IN ($placeholders)
        ORDER BY ${DbConstants.colProductId} DESC
        ''',
        [AppConstants.statusSold, ...fullyPaidIds],
      );
    }
    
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

  // --- Edit Product Method ---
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
            title: const Text('تعديل المنتج'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'اسم المنتج'),
                  ),
                  TextField(
                    controller: weightController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'الوزن (g)'),
                  ),
                  DropdownButtonFormField<String>(
                    value: tempKarat,
                    decoration: const InputDecoration(labelText: 'الكارات'),
                    items: AppConstants.newGoldAllowedKarats.map((k) {
                      return DropdownMenuItem(value: k.toString(), child: Text('$k'));
                    }).toList(),
                    onChanged: (v) => setDialogState(() => tempKarat = v!),
                  ),
                  TextField(
                    controller: costController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'تكلفة المصنعية'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: tempStatus,
                    decoration: const InputDecoration(labelText: 'الحالة'),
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
                child: const Text('الغاء'),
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
                      const SnackBar(content: Text('تم تحديث المنتج!')),
                    );
                    _refreshList(); // Refresh UI
                  }
                },
                child: const Text('حفظ'),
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
        title: const Text('قائمة المخزون'),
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
                'قائمة المخزون فارغة.',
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
                  product.name.isEmpty ? 'منتج #${product.id}' : product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${product.weight}g - ${product.karat}k\nالتكلفة: \$${product.manfCost.toStringAsFixed(2)}',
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