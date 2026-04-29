import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/supplier_model.dart';
import '../models/inbound_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import '../models/used_gold_purchase_model.dart';
import '../core/constants/app_constants.dart';

class DevUtils {
  /// Wipes the entire database file.
  /// The app needs to be restarted (hot reload might not be enough) for this to take full effect.
  static Future<void> resetDatabase() async {
    final dbPath = join(await getDatabasesPath(), DbConstants.dbName);
    await deleteDatabase(dbPath);
  }

  /// Generates dummy data for testing the app workflow
  static Future<void> seedSampleData() async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;

    // 1. Insert Suppliers
    await dbHelper.insertSupplier(SupplierModel(
      name: 'Alpha Gold Corp',
      phone: '555-0101',
      type: AppConstants.supplierTypeConsecutive,
    ));
    
    await dbHelper.insertSupplier(SupplierModel(
      name: 'Beta Gems (Offer)',
      phone: '555-0102',
      type: AppConstants.supplierTypeOffer,
    ));

    // Get suppliers list
    final suppliers = await dbHelper.getSuppliers();
    if (suppliers.isEmpty) return;
    final supplierId = suppliers.first.id!;

    // 2. Create an Inbound Shipment
    final inboundDate = DateTime.now().toIso8601String().split('T')[0];
    final productsToSeed = [
      ProductModel(
        name: 'Gold Ring 750',
        weight: 5.0,
        karat: 750,
        manfCost: 100.0,
        status: AppConstants.statusAvailable,
        inboundId: 0, // Temp ID
      ),
      ProductModel(
        name: 'Gold Chain 750',
        weight: 12.5,
        karat: 750,
        manfCost: 150.0,
        status: AppConstants.statusAvailable,
        inboundId: 0,
      ),
      ProductModel(
        name: 'Gold Earring 750',
        weight: 3.2,
        karat: 750,
        manfCost: 50.0,
        status: AppConstants.statusAvailable,
        inboundId: 0,
      ),
    ];

    final inbound = InboundModel(
      supplierId: supplierId,
      date: inboundDate,
      totalManfBill: 300.0, // Sum of costs
    );

    // Insert Inbound and Products (Transaction)
    await dbHelper.insertInboundWithProducts(inbound, productsToSeed);

    // 3. Create a Sale (Sell one item)
    // We need to fetch the product we just inserted to get its real ID
    final availableProducts = await dbHelper.getAvailableProducts();
    if (availableProducts.isNotEmpty) {
      final productToSell = availableProducts.first;
      
      await dbHelper.insertSale(SaleModel(
        productId: productToSell.id!,
        customerName: 'John Doe',
        customerPhone: '555-9999',
        saleDate: inboundDate,
        goldPriceAtSale: 65.0,
        totalAmount: productToSell.weight * 65.0,
        amountPaid: productToSell.weight * 65.0, // Full payment
        balance: 0.0,
      ));
    }

    // 4. Add Used Gold Purchase (730 Pool)
    await dbHelper.insertUsedGold(UsedGoldPurchaseModel(
      sellerName: 'Jane Smith',
      weight: 20.0,
      price730AtPurchase: 60.0,
      totalCashPaid: 1200.0,
      status: AppConstants.usedStatusInStore,
    ));

    // 5. Add Price Logs
    await db.insert(DbConstants.tablePriceLogs, {
      'date': inboundDate,
      'karat': 750,
      'price': 65.0,
    });
    await db.insert(DbConstants.tablePriceLogs, {
      'date': inboundDate,
      'karat': 705,
      'price': 61.0,
    });
    await db.insert(DbConstants.tablePriceLogs, {
      'date': inboundDate,
      'karat': 730,
      'price': 58.0,
    });
  }
}