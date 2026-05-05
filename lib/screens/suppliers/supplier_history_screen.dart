import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../core/constants/db_constants.dart';
import '../../core/constants/app_constants.dart';

class SupplierHistoryScreen extends StatefulWidget {
  final int supplierId;
  final String supplierName;

  const SupplierHistoryScreen({super.key, required this.supplierId, required this.supplierName});

  @override
  State<SupplierHistoryScreen> createState() => _SupplierHistoryScreenState();
}

class _SupplierHistoryScreenState extends State<SupplierHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = _fetchHistory();
  }

  Future<List<Map<String, dynamic>>> _fetchHistory() async {
    final db = await DatabaseHelper().database;

    //1. Get Inbounds (Take Gold 750/705)
    final inbounds = await db.query(
      DbConstants.tableInbounds,
      where: '${DbConstants.colSupplierId} = ?',
      whereArgs: [widget.supplierId],
      orderBy: '${DbConstants.colInboundDate} DESC',
    );

    // 2. Get Cash Settlements (Give Cash)
    final cashSettlements = await db.query(
      DbConstants.tableCashSettlements,
      where: '${DbConstants.colSupplierId} = ?',
      whereArgs: [widget.supplierId],
      orderBy: '${DbConstants.colInboundDate} DESC', // Uses 'date' column in DB
    );

    // 3. Get Gold Settlements (Give 730, Take 750/705 Credit)
    final goldSettlements = await db.query(
      DbConstants.tableGoldSettlements,
      where: '${DbConstants.colSupplierId} = ?',
      whereArgs: [widget.supplierId],
      orderBy: '${DbConstants.colSettlementDate} DESC',
    );

    // --- Normalize into List for Table ---
    List<Map<String, dynamic>> transactions = [];

    // Process Inbounds
    for (var row in inbounds) {
      transactions.add({
        'type': 'Inbound',
        'takeCash': 0.0,
        'giveCash': 0.0,
        'takeGoldUnknown': 0.0,
        'giveGoldUnknown': 0.0,
        'giveGold750_705': row[DbConstants.colInboundTotalManfBill] ?? 0.0,
        'takeDate': row[DbConstants.colInboundDate],
        'giveDate': null,
      });
    }

    // Process Cash Settlements (Paying Debt)
    for (var row in cashSettlements) {
      transactions.add({
        'type': 'Payment',
        'takeCash': 0.0,
        'giveCash': row[DbConstants.colCashAmount] ?? 0.0,
        'takeGoldUnknown': 0.0,
        'giveGoldUnknown': 0.0,
        'giveGold750_705': 0.0,
        'takeDate': null,
        'giveDate': row[DbConstants.colInboundDate],
      });
    }

    // Process Gold Settlements (Paying Debt with 730)
    for (var row in goldSettlements) {
      transactions.add({
        'type': 'Settlement',
        'takeCash': 0.0,
        'giveCash': 0.0,
        'takeGoldUnknown': 0.0,
        'giveGoldUnknown': row[DbConstants.colRawWeightSent] ?? 0.0,
        'giveGold750_705': 0.0,
        'takeDate': null,
        'giveDate': row[DbConstants.colSettlementDate],
      });
    }

    return transactions;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('History: ${widget.supplierName}'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No history found for this supplier.'));
          }

          final history = snapshot.data!;

          // --- FIX: Wrap DataTable in Horizontal Scroll View ---
          return SingleChildScrollView(
            scrollDirection: Axis.vertical, // Allow vertical scrolling for rows
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal, // Allow horizontal scrolling for columns
              child: DataTable(
                columns: [
                  _buildColumn('Type'),
                  _buildColumn('Take Cash'),
                  _buildColumn('Give Cash'),
                  _buildColumn('Take Gold (Unknown)'),
                  _buildColumn('Give Gold (Unknown)'),
                  _buildColumn('Give Gold (750/705)'),
                  _buildColumn('Take Date'),
                  _buildColumn('Give Date'),
                ],
                rows: List.generate(history.length, (index) {
                  final row = history[index];
                  return DataRow(
                    cells: [
                      _buildCell(row['type']),
                      _buildCurrencyCell(row['takeCash']),
                      _buildCurrencyCell(row['giveCash']),
                      _buildWeightCell(row['takeGoldUnknown']),
                      _buildWeightCell(row['giveGoldUnknown']),
                      _buildWeightCell(row['giveGold750_705']),
                      _buildDateCell(row['takeDate']),
                      _buildDateCell(row['giveDate']),
                    ],
                  );
                }),
              ),
            ),
          );
        },
      ),
    );
  }

  DataColumn _buildColumn(String title) {
    return DataColumn(
      label: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  DataCell _buildCell(dynamic value) {
    return DataCell(Text(value?.toString() ?? '-'));
  }

  DataCell _buildCurrencyCell(double? val) {
    return DataCell(
      Text(val != null && val! > 0 ? '\$${val!.toStringAsFixed(2)}' : '-'),
    );
  }

  DataCell _buildWeightCell(double? val) {
    return DataCell(
      Text(val != null && val! > 0 ? '${val!.toStringAsFixed(2)} g' : '-'),
    );
  }

  DataCell _buildDateCell(String? date) {
    return DataCell(Text(date ?? '-'));
  }
}