import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:async';
import '../core/constants/app_constants.dart';
import '../core/constants/db_constants.dart';
import '../models/profit_model.dart';
import '../models/supplier_model.dart';
import '../models/inbound_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import '../models/used_gold_purchase_model.dart';
import '../models/gold_settlement_model.dart';
import '../models/cash_settlement_model.dart';

class DatabaseHelper {
  // Singleton Pattern
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DbConstants.dbName);

    return await openDatabase(
      path,
      version: DbConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create all tables using the scripts defined in db_constants
    for (String script in DbConstants.createScripts) {
      await db.execute(script);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle future DB upgrades here if needed
  }

  // ==============================
  // SUPPLIERS
  // ==============================
  Future<int> insertSupplier(SupplierModel supplier) async {
    final db = await database;
    return await db.insert(DbConstants.tableSuppliers, supplier.toMap());
  }

  Future<List<SupplierModel>> getSuppliers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(DbConstants.tableSuppliers);
    return List.generate(maps.length, (i) => SupplierModel.fromMap(maps[i]));
  }

  // ==============================
  // INBOUNDS & PRODUCTS (Transactional)
  // ==============================
  // Inserts an Inbound record and multiple Products in a single transaction
  Future<int> insertInboundWithProducts(
    InboundModel inbound, 
    List<ProductModel> products
  ) async {
    final db = await database;
    int inboundId = 0;

    await db.transaction((txn) async {
      // 1. Insert Inbound
      inboundId = await txn.insert(DbConstants.tableInbounds, inbound.toMap());
      
      // 2. Insert associated Products
      for (var product in products) {
        // Link product to the newly created inbound
        product = product.copyWith(inboundId: inboundId);
        await txn.insert(DbConstants.tableProducts, product.toMap());
      }
    });

    return inboundId;
  }

  Future<List<InboundModel>> getInbounds() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      DbConstants.tableInbounds,
      orderBy: '${DbConstants.colInboundDate} DESC'
    );
    return List.generate(maps.length, (i) => InboundModel.fromMap(maps[i]));
  }

  // ==============================
  // PRODUCTS
  // ==============================
  Future<List<ProductModel>> getAvailableProducts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      DbConstants.tableProducts,
      where: '${DbConstants.colProductStatus} = ?',
      whereArgs: [AppConstants.statusAvailable],
    );
    return List.generate(maps.length, (i) => ProductModel.fromMap(maps[i]));
  }

  Future<ProductModel?> getProductById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      DbConstants.tableProducts,
      where: '${DbConstants.colProductId} = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return ProductModel.fromMap(maps.first);
  }

  Future<int> updateProductStatus(int productId, String newStatus) async {
    final db = await database;
    return await db.update(
      DbConstants.tableProducts,
      {DbConstants.colProductStatus: newStatus},
      where: '${DbConstants.colProductId} = ?',
      whereArgs: [productId],
    );
  }

  // ==============================
  // SALES
  // ==============================
  Future<int> insertSale(SaleModel sale) async {
    final db = await database;
    return await db.insert(DbConstants.tableSales, sale.toMap());
  }

  // ==============================
  // USED GOLD (730 POOL)
  // ==============================
  Future<int> insertUsedGold(UsedGoldPurchaseModel usedGold) async {
    final db = await database;
    return await db.insert(DbConstants.tableUsedGoldPurchases, usedGold.toMap());
  }

  Future<List<UsedGoldPurchaseModel>> getUsedGoldLedger() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      DbConstants.tableUsedGoldPurchases,
      orderBy: '${DbConstants.colUGId} DESC'
    );
    return List.generate(maps.length, (i) => UsedGoldPurchaseModel.fromMap(maps[i]));
  }

  // Aggregation: Get total 730 weight available in store
  Future<num> getInStore730Pool() async {
    final db = await database;
    final results = await db.rawQuery(
      'SELECT SUM(${DbConstants.colUGWeight}) as total FROM ${DbConstants.tableUsedGoldPurchases} WHERE ${DbConstants.colUGStatus} = ?',
      [AppConstants.usedStatusInStore]
    );
    return Sqflite.firstIntValue(results) ?? 0.0; // Note: result is double, Sqflite helper handles int, but we need double
  }

  // ==============================
  // SETTLEMENTS
  // ==============================
  Future<int> insertGoldSettlement(GoldSettlementModel settlement) async {
    final db = await database;
    return await db.insert(DbConstants.tableGoldSettlements, settlement.toMap());
  }

  Future<int> insertCashSettlement(CashSettlementModel settlement) async {
    final db = await database;
    return await db.insert(DbConstants.tableCashSettlements, settlement.toMap());
  }
  
  // Helper to get total Gold Debt for a supplier
  // Logic: (Sum of Product Weights in Inbounds) - (Sum of Credited Weight in Settlements)
  // Note: This is a simplified view. Ideally, you might sum raw inbound weight if products aren't sold yet,
  // but the requirement says "Owner pay gold debt (new gold from phase 1)". 
  // We will assume the debt is the sum of products received in that inbound.
  Future<Map<String, double>> getSupplierDebts(int supplierId) async {
    final db = await database;
    
    // 1. Total New Gold Received (From Products linked to supplier's inbounds)
    // We join Inbounds and Products
    final List<Map> receivedResults = await db.rawQuery('''
      SELECT SUM(p.${DbConstants.colProductWeight}) as total
      FROM ${DbConstants.tableProducts} p
      INNER JOIN ${DbConstants.tableInbounds} i ON p.${DbConstants.colInboundId} = i.${DbConstants.colInboundId}
      WHERE i.${DbConstants.colSupplierId} = ?
    ''', [supplierId]);
    
    double totalReceived = (receivedResults.first['total'] as num?)?.toDouble() ?? 0.0;

    // 2. Total Gold Settled (Sent back)
    final List<Map> settledResults = await db.rawQuery('''
      SELECT SUM(${DbConstants.colSupplierCreditedWeight}) as total
      FROM ${DbConstants.tableGoldSettlements}
      WHERE ${DbConstants.colSupplierId} = ?
    ''', [supplierId]);

    double totalSettled = (settledResults.first['total'] as num?)?.toDouble() ?? 0.0;

    // 3. Total Cash Bill (From Inbounds)
    final List<Map> billResults = await db.rawQuery('''
      SELECT SUM(${DbConstants.colInboundTotalManfBill}) as total
      FROM ${DbConstants.tableInbounds}
      WHERE ${DbConstants.colSupplierId} = ?
    ''', [supplierId]);

    double totalBill = (billResults.first['total'] as num?)?.toDouble() ?? 0.0;

    // 4. Total Cash Paid
    final List<Map> cashPaidResults = await db.rawQuery('''
      SELECT SUM(${DbConstants.colCashAmount}) as total
      FROM ${DbConstants.tableCashSettlements}
      WHERE ${DbConstants.colSupplierId} = ?
    ''', [supplierId]);

    double totalCashPaid = (cashPaidResults.first['total'] as num?)?.toDouble() ?? 0.0;

    return {
      'goldDebt': totalReceived - totalSettled,
      'cashDebt': totalBill - totalCashPaid
    };
  }
  
    // --- Update Full Product Details (For Editing) ---
  Future<int> updateProduct(ProductModel product) async {
    final db = await database;
    return await db.update(
      DbConstants.tableProducts,
      product.toMap(),
      where: '${DbConstants.colProductId} = ?',
      whereArgs: [product.id],
    );
  }

   // --- Sales History for Reports ---
  Future<List<Map<String, dynamic>>> getSalesLogsWithProducts() async {
    final db = await database;
    final List<Map<String, dynamic>> results = await db.rawQuery('''
      SELECT 
        s.${DbConstants.colSaleId},
        s.${DbConstants.colProductId},      
        s.${DbConstants.colCustomerName},
        s.${DbConstants.colSaleDate},
        s.${DbConstants.colGoldPriceAtSale},
        s.${DbConstants.colTotalAmount},
        s.${DbConstants.colAmountPaid},
        s.${DbConstants.colBalance},
        p.${DbConstants.colProductName} as prodName,
        p.${DbConstants.colProductWeight} as prodWeight,
        p.${DbConstants.colProductKarat} as prodKarat
      FROM ${DbConstants.tableSales} s
      INNER JOIN ${DbConstants.tableProducts} p ON s.${DbConstants.colProductId} = p.${DbConstants.colProductId}
      ORDER BY s.${DbConstants.colSaleId} DESC
    ''');
    return results;
  }

  // --- Inventory Reports Helper ---
  // Fetches all inbounds and populates their products list
  Future<List<InboundModel>> getInboundsWithProducts() async {
    final db = await database;
    
    // 1. Get all Inbounds
    final List<Map<String, dynamic>> inboundMaps = await db.query(
      DbConstants.tableInbounds,
      orderBy: '${DbConstants.colInboundDate} DESC',
    );

    List<InboundModel> inbounds = [];

    for (var inboundMap in inboundMaps) {
      // 2. Get products for this specific inbound
      final List<Map<String, dynamic>> productMaps = await db.query(
        DbConstants.tableProducts,
        where: '${DbConstants.colInboundId} = ?',
        whereArgs: [inboundMap[DbConstants.colInboundId]],
      );

      List<ProductModel> products = productMaps
          .map((p) => ProductModel.fromMap(p))
          .toList();

      // 3. Create Inbound model with products
      final inbound = InboundModel.fromMap(inboundMap);
      inbounds.add(inbound.copyWith(products: products));
    }

    return inbounds;
  }
  Future<void> refundSale(int saleId, int productId) async {
    final db = await database;
    
    await db.transaction((txn) async {
      // 1. Restore Product to Available Inventory
      await txn.update(
        DbConstants.tableProducts,
        {DbConstants.colProductStatus: AppConstants.statusAvailable},
        where: '${DbConstants.colProductId} = ?',
        whereArgs: [productId],
      );

      // 2. Delete the Sale Record (To fix Profit/Sales calculations)
      await txn.delete(
        DbConstants.tableSales,
        where: '${DbConstants.colSaleId} = ?',
        whereArgs: [saleId],
      );
    });
  }
   // --- Profit Generation Logic ---

  // Check if profit record already exists for a date
  Future<bool> checkProfitExists(String date) async {
    final db = await database;
    final results = await db.query(
      DbConstants.tableProfit,
      where: '${DbConstants.colProfitDate} = ?',
      whereArgs: [date],
    );
    return results.isNotEmpty;
  }

  // Get Total Sales Revenue for a date
  Future<double> getDailySalesSum(String date) async {
    final db = await database;
    final results = await db.rawQuery(
      'SELECT SUM(${DbConstants.colTotalAmount}) as total FROM ${DbConstants.tableSales} WHERE ${DbConstants.colSaleDate} = ?',
      [date],
    );
    return (results.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // Get Total Manufacturing Costs Paid for a date
  Future<double> getDailyManfCostSum(String date) async {
    final db = await database;
    // Note: Cash settlements store date in 'date' column (mapped from colInboundDate in model)
    final results = await db.rawQuery(
      'SELECT SUM(${DbConstants.colCashAmount}) as total FROM ${DbConstants.tableCashSettlements} WHERE ${DbConstants.colInboundDate} = ?',
      [date],
    );
    return (results.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // Insert Profit Record
  Future<int> insertProfit(ProfitModel profit) async {
    final db = await database;
    return await db.insert(DbConstants.tableProfit, profit.toMap());
  }

    // --- Payment Update ---
  // Updates amount paid and recalculates balance
  Future<void> updateSalePayment(int saleId, double additionalPayment) async {
    final db = await database;
    
    // 1. Get current sale data
    final List<Map<String, dynamic>> results = await db.query(
      DbConstants.tableSales,
      where: '${DbConstants.colSaleId} = ?',
      whereArgs: [saleId],
    );

    if (results.isEmpty) return;
    final currentSale = results.first;
    
    final double currentPaid = currentSale[DbConstants.colAmountPaid] as double;
    final double totalAmount = currentSale[DbConstants.colTotalAmount] as double;

    // 2. Calculate new values
    final double newPaid = currentPaid + additionalPayment;
    final double newBalance = totalAmount - newPaid;

    // 3. Update DB
    await db.update(
      DbConstants.tableSales,
      {
        DbConstants.colAmountPaid: newPaid,
        DbConstants.colBalance: newBalance,
      },
      where: '${DbConstants.colSaleId} = ?',
      whereArgs: [saleId],
    );
  }

    // Returns a list of Product IDs that are fully paid off
  Future<List<int>> getFullyPaidProductIds() async {
    final db = await database;
    
    // Query Sales table for items where Balance is effectively 0
    final List<Map<String, dynamic>> results = await db.rawQuery('''
      SELECT DISTINCT ${DbConstants.colProductId}
      FROM ${DbConstants.tableSales}
      WHERE ${DbConstants.colBalance} <= 0.01
    ''');

    // Extract the list of IDs
    return results.map((e) => e[DbConstants.colProductId] as int).toList();
  }

  Future<void> deleteUsedGoldPurchase(int id) async {
    final db = await database;
    await db.delete(
      DbConstants.tableUsedGoldPurchases,
      where: '${DbConstants.colUGId} = ?',
      whereArgs: [id],
    );
  }
}

