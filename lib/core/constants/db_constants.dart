class DbConstants {
  // Database Info
  static const String dbName = 'gold_store.db';
  static const int dbVersion = 1;

  // Table Names
  static const String tableSuppliers = 'suppliers';
  static const String tableInbounds = 'inbounds';
  static const String tableProducts = 'products';
  static const String tableSales = 'sales';
  static const String tableUsedGoldPurchases = 'used_gold_purchases';
  static const String tableGoldSettlements = 'gold_settlements';
  static const String tableCashSettlements = 'cash_settlements';
  static const String tablePriceLogs = 'price_logs';
  static const String tableProfit = 'profit';

  // --- Column Names: Suppliers ---
  static const String colSupplierId = 'supplier_id';
  static const String colSupplierName = 'name';
  static const String colSupplierPhone = 'phone';
  static const String colSupplierType = 'type'; // Consecutive, Offer

  // --- Column Names: Inbounds ---
  static const String colInboundId = 'inbound_id';
  static const String colInboundDate = 'date';
  static const String colInboundTotalManfBill = 'total_manf_bill';

  // --- Column Names: Products ---
  static const String colProductId = 'product_id';
  static const String colProductName = 'name';
  static const String colProductWeight = 'weight';
  static const String colProductKarat = 'karat'; // 750, 705
  static const String colProductManfCost = 'manf_cost';
  static const String colProductStatus = 'status'; // Available, Sold, Multi-Payment

  // --- Column Names: Sales ---
  static const String colSaleId = 'sale_id';
  static const String colSaleDate = 'sale_date';
  static const String colCustomerName = 'customer_name';
  static const String colCustomerPhone = 'customer_phone';
  static const String colGoldPriceAtSale = 'gold_price_at_sale';
  static const String colTotalAmount = 'total_amount';
  static const String colAmountPaid = 'amount_paid';
  static const String colBalance = 'balance';

  // --- Column Names: Used Gold Purchases ---
  static const String colUGId = 'ug_id';
  static const String colSellerName = 'seller_name';
  static const String colUGWeight = 'weight';
  static const String colPrice730AtPurchase = 'price_730_at_purchase';
  static const String colUGTotalCashPaid = 'total_cash_paid';
  static const String colUGStatus = 'status'; // In-Store, SentToSupplier

  // --- Column Names: Gold Settlements ---
  static const String colSettlementId = 'settlement_id';
  static const String colSettlementDate = 'date';
  static const String colRawWeightSent = 'raw_weight_sent';
  static const String colSupplierCreditedWeight = 'supplier_credited_weight';
  static const String colTargetKarat = 'target_karat'; // 750 or 705

  // --- Column Names: Cash Settlements ---
  static const String colCashSettlementId = 'cash_settlement_id';
  static const String colCashAmount = 'amount';

  // --- Column Names: Price Logs ---
  static const String colPriceLogId = 'id';
  static const String colPriceLogDate = 'date';
  static const String colPriceLogKarat = 'karat';
  static const String colPriceLogPrice = 'price';

  // --- Column Names: Profit ---
  static const String colProfitId = 'profit_id';
  static const String colProfitDate = 'date';
  static const String colTotalSalesRevenue = 'total_sales_revenue';
  static const String colTotalManfCostsPaid = 'total_manf_costs_paid';
  static const String colGoldSpreadProfit = 'gold_spread_profit';
  static const String colNetProfit = 'net_profit';

  // List of Create Table Scripts
  static List<String> get createScripts => [
        _createSuppliersTable,
        _createInboundsTable,
        _createProductsTable,
        _createSalesTable,
        _createUsedGoldPurchasesTable,
        _createGoldSettlementsTable,
        _createCashSettlementsTable,
        _createPriceLogsTable,
        _createProfitTable,
      ];

  // --- SQL Scripts ---

  static const String _createSuppliersTable = '''
    CREATE TABLE $tableSuppliers (
      $colSupplierId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colSupplierName TEXT NOT NULL,
      $colSupplierPhone TEXT,
      $colSupplierType TEXT NOT NULL
    )
  ''';

  static const String _createInboundsTable = '''
    CREATE TABLE $tableInbounds (
      $colInboundId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colSupplierId INTEGER NOT NULL,
      $colInboundDate TEXT NOT NULL,
      $colInboundTotalManfBill REAL NOT NULL,
      FOREIGN KEY ($colSupplierId) REFERENCES $tableSuppliers ($colSupplierId)
    )
  ''';

  static const String _createProductsTable = '''
    CREATE TABLE $tableProducts (
      $colProductId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colInboundId INTEGER NOT NULL,
      $colProductName TEXT,
      $colProductWeight REAL NOT NULL,
      $colProductKarat INTEGER NOT NULL,
      $colProductManfCost REAL NOT NULL,
      $colProductStatus TEXT NOT NULL,
      FOREIGN KEY ($colInboundId) REFERENCES $tableInbounds ($colInboundId)
    )
  ''';

  static const String _createSalesTable = '''
    CREATE TABLE $tableSales (
      $colSaleId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colProductId INTEGER NOT NULL,
      $colCustomerName TEXT NOT NULL,
      $colCustomerPhone TEXT,
      $colSaleDate TEXT NOT NULL,
      $colGoldPriceAtSale REAL NOT NULL,
      $colTotalAmount REAL NOT NULL,
      $colAmountPaid REAL NOT NULL,
      $colBalance REAL NOT NULL,
      FOREIGN KEY ($colProductId) REFERENCES $tableProducts ($colProductId)
    )
  ''';

  static const String _createUsedGoldPurchasesTable = '''
    CREATE TABLE $tableUsedGoldPurchases (
      $colUGId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colSellerName TEXT NOT NULL,
      $colUGWeight REAL NOT NULL,
      $colPrice730AtPurchase REAL NOT NULL,
      $colUGTotalCashPaid REAL NOT NULL,
      $colUGStatus TEXT NOT NULL
    )
  ''';

  static const String _createGoldSettlementsTable = '''
    CREATE TABLE $tableGoldSettlements (
      $colSettlementId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colSupplierId INTEGER NOT NULL,
      $colSettlementDate TEXT NOT NULL,
      $colRawWeightSent REAL NOT NULL,
      $colSupplierCreditedWeight REAL NOT NULL,
      $colTargetKarat INTEGER NOT NULL,
      FOREIGN KEY ($colSupplierId) REFERENCES $tableSuppliers ($colSupplierId)
    )
  ''';

  static const String _createCashSettlementsTable = '''
    CREATE TABLE $tableCashSettlements (
      $colCashSettlementId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colSupplierId INTEGER NOT NULL,
      $colInboundId INTEGER NOT NULL,
      $colCashAmount REAL NOT NULL,
      $colInboundDate TEXT NOT NULL,
      FOREIGN KEY ($colSupplierId) REFERENCES $tableSuppliers ($colSupplierId),
      FOREIGN KEY ($colInboundId) REFERENCES $tableInbounds ($colInboundId)
    )
  ''';

  static const String _createPriceLogsTable = '''
    CREATE TABLE $tablePriceLogs (
      $colPriceLogId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colPriceLogDate TEXT NOT NULL,
      $colPriceLogKarat INTEGER NOT NULL,
      $colPriceLogPrice REAL NOT NULL
    )
  ''';

  static const String _createProfitTable = '''
    CREATE TABLE $tableProfit (
      $colProfitId INTEGER PRIMARY KEY AUTOINCREMENT,
      $colProfitDate TEXT NOT NULL,
      $colTotalSalesRevenue REAL NOT NULL,
      $colTotalManfCostsPaid REAL NOT NULL,
      $colGoldSpreadProfit REAL NOT NULL,
      $colNetProfit REAL NOT NULL
    )
  ''';
}