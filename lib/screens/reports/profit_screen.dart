import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../models/profit_model.dart';

class ProfitScreen extends StatefulWidget {
  const ProfitScreen({super.key});

  @override
  State<ProfitScreen> createState() => _ProfitScreenState();
}

class _ProfitScreenState extends State<ProfitScreen> {
  late Future<List<ProfitModel>> _profitsFuture;

  @override
  void initState() {
    super.initState();
    _profitsFuture = _fetchProfits();
  }

  Future<List<ProfitModel>> _fetchProfits() async {
    final db = await DatabaseHelper().database;
    final List<Map<String, dynamic>> maps = await db.query(
      'profit',
      orderBy: 'date DESC',
    );
    return maps.map((map) => ProfitModel.fromMap(map)).toList();
  }

  void _refresh() {
    setState(() {
      _profitsFuture = _fetchProfits();
    });
  }

  // --- NEW: Generate Profit Logic ---
  Future<void> _generateProfitRecord() async {
    // Pick Date
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );

    if (pickedDate == null) return;

    final dateString = pickedDate.toIso8601String().split('T')[0];

    // Check if exists
    final exists = await DatabaseHelper().checkProfitExists(dateString);
    if (exists && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profit record for this date already exists!')),
      );
      return;
    }

    // Show Loading
    if (mounted) showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Center(child: CircularProgressIndicator()));

    try {
      // Calculate
      final totalRevenue = await DatabaseHelper().getDailySalesSum(dateString);
      final totalManfCost = await DatabaseHelper().getDailyManfCostSum(dateString);
      
      // Note: GoldSpreadProfit is complex to calculate without raw gold cost basis.
      // We set it to 0 or approximate it here.
      // Net Profit = Revenue - ManfCostsPaid
      final netProfit = totalRevenue - totalManfCost;

      final profitRecord = ProfitModel(
        date: dateString,
        totalSalesRevenue: totalRevenue,
        totalManfCostsPaid: totalManfCost,
        goldSpreadProfit: 0.0, // Placeholder
        netProfit: netProfit,
      );

      await DatabaseHelper().insertProfit(profitRecord);
      
      if (mounted) {
        Navigator.pop(context); // Close loader
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profit Record Generated!')),
        );
        _refresh();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profit Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          )
        ],
      ),
      body: FutureBuilder<List<ProfitModel>>(
        future: _profitsFuture,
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
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'No profit records found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 18),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Press the + button to generate a report for a specific day.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final profits = snapshot.data!;

          return ListView.separated(
            padding: const EdgeInsets.all(8.0),
            itemCount: profits.length,
            separatorBuilder: (ctx, index) => const Divider(),
            itemBuilder: (context, index) {
              final profit = profits[index];
              
              // Color coding for Net Profit
              final netProfitColor = profit.netProfit >= 0 ? Colors.green : Colors.red;

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Date
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            profit.date,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Icon(Icons.trending_up, color: Colors.grey),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Revenue
                      _buildRow('Total Revenue', profit.totalSalesRevenue, Colors.green),
                      _buildRow('Manf. Costs Paid', profit.totalManfCostsPaid, Colors.redAccent),
                      _buildRow('Gold Spread Profit', profit.goldSpreadProfit, Colors.blue),
                      
                      const Divider(height: 24),

                      // Net Profit (Big and Bold)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'NET PROFIT',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '\$${profit.netProfit.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: netProfitColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      
      // --- NEW: Floating Action Button ---
      floatingActionButton: FloatingActionButton(
        onPressed: _generateProfitRecord,
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.calculate, color: Colors.white),
      ),
    );
  }

  Widget _buildRow(String label, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(
            '\$${value.toStringAsFixed(2)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}