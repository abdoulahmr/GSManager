import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/inbound_model.dart';
import '../../models/product_model.dart';
import '../../core/constants/app_constants.dart';

class InventoryReportScreen extends StatefulWidget {
  const InventoryReportScreen({super.key});

  @override
  State<InventoryReportScreen> createState() => _InventoryReportScreenState();
}

class _InventoryReportScreenState extends State<InventoryReportScreen> {
  int _selectedTabIndex = 0; // 0: Brut (Total), 1: Net (Current)
  List<InboundModel> _allInbounds = [];
  List<ProductModel> _allProductsFlat = []; // Flattened list for easier calculation
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    _allInbounds = await DatabaseHelper().getInboundsWithProducts();
    
    // Flatten products into one list for easier stats
    _allProductsFlat = [];
    for (var inbound in _allInbounds) {
      if (inbound.products != null) {
        _allProductsFlat.addAll(inbound.products! as Iterable<ProductModel>);
      }
    }
    
    setState(() => _isLoading = false);
  }

  // --- Stats Helpers ---

  // Brut: Sum of EVERYTHING received
  Map<String, dynamic> _getBrutStats() {
    double totalWeight = 0;
    double totalCost = 0;
    int totalCount = _allProductsFlat.length;

    for (var p in _allProductsFlat) {
      totalWeight += p.weight;
      totalCost += p.manfCost;
    }
    return {'weight': totalWeight, 'cost': totalCost, 'count': totalCount};
  }

  // Net: Sum of UNSOLD items (Available + Multi-Payment only)
  Map<String, dynamic> _getNetStats() {
    double totalWeight = 0;
    double totalCost = 0;
    int totalCount = 0;

    for (var p in _allProductsFlat) {
      if (p.status != AppConstants.statusSold) {
        totalWeight += p.weight;
        totalCost += p.manfCost;
        totalCount++;
      }
    }
    return {'weight': totalWeight, 'cost': totalCost, 'count': totalCount};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الجرد المخزني'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // --- Tabs ---
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(label: Text('الإجمالي'), value: 0),
                      ButtonSegment(label: Text('الصافي'), value: 1),
                    ],
                    selected: {_selectedTabIndex},
                    onSelectionChanged: (Set<int> newSelection) {
                      setState(() {
                        _selectedTabIndex = newSelection.first;
                      });
                    },
                  ),
                ),
                const Divider(height: 1),

                // --- Content ---
                Expanded(
                  child: _buildContent(),
                ),
              ],
            ),
    );
  }

  Widget _buildContent() {
    if (_allProductsFlat.isEmpty) {
      return const Center(child: Text('لا توجد بيانات جرد.'));
    }

    if (_selectedTabIndex == 0) {
      // --- BRUT VIEW ---
      final stats = _getBrutStats();
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildStatCard('إجمالي الذهب المستلم', stats['count'].toString(), Icons.inventory, Colors.blue),
            const SizedBox(height: 16),
            _buildStatCard('الوزن الإجمالي (النقي)', '${stats['weight'].toStringAsFixed(2)} g', Icons.scale, Colors.orange),
            const SizedBox(height: 16),
            _buildStatCard('التكلفة الإجمالية (النقي)', 'دج ${stats['cost'].toStringAsFixed(2)}', Icons.money, Colors.green),
            const SizedBox(height: 24),
          ],
        ),
      );
    } else {
      // --- NET VIEW ---
      final stats = _getNetStats();
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildStatCard('العناصر الحالية في المخزون', stats['count'].toString(), Icons.inventory, Colors.blue),
            const SizedBox(height: 16),
            _buildStatCard('الوزن الحالي (النقي)', '${stats['weight'].toStringAsFixed(2)} g', Icons.scale, Colors.orange),
            const SizedBox(height: 16),
            _buildStatCard('التكلفة الحالية (النقي)', 'دج ${stats['cost'].toStringAsFixed(2)}', Icons.money, Colors.green),
            const SizedBox(height: 24),
          ],
        ),
      );
    }
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(24.0),
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 16)),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}