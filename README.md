# gsmanagment
Here is the detailed file structure and roadmap for the Gold Store Management System.

### **Root Configuration**
*   `pubspec.yaml` : Define dependencies (sqflite, path, intl, flutter_riverpod).
*   `lib/main.dart` : App entry point. Initialize `ProviderScope` (Riverpod) and set up the `MaterialApp` theme.

---

### **1. Core & Constants (`lib/core/`)**
*   `lib/core/constants/db_constants.dart`
    *   Defines Table Names (`tableSuppliers`, `tableInbounds`, etc.).
    *   Defines Column Names (`colSupplierId`, `colWeight`, etc.).
    *   Contains raw SQL `CREATE TABLE` strings for all 9 tables.
*   `lib/core/constants/app_constants.dart`
    *   App colors, text styles.
    *   Default Karat values (`const KARAT_NEW = [750, 705]`, `const KARAT_USED = 730`).

### **2. Utilities (`lib/utils/`)**
*   `lib/utils/formatters.dart`
    *   `formatCurrency(double amount)`: Formats numbers as currency (e.g., "$1,200.00").
    *   `formatDate(DateTime date)`: Formats dates for display.
*   `lib/utils/calculations.dart`
    *   **Crucial Logic File**.
    *   `calculate730to750Conversion(double weight730, double price730, double price750)`: Returns the credited weight.
    *   `calculateNetCash(double salePrice, double usedGoldValue)`: Returns the "Give or Get" amount for Trade-ins.
    *   `calculateKaratPureWeight(double weight, int karat)`: Helper for calculating actual gold content (24k basis).

---

### **3. Data Models (`lib/models/`)**
One file per database table to keep code clean.
*   `lib/models/supplier_model.dart`
*   `lib/models/inbound_model.dart`
*   `lib/models/product_model.dart`
*   `lib/models/sale_model.dart`
*   `lib/models/used_gold_purchase_model.dart`
*   `lib/models/gold_settlement_model.dart`
*   `lib/models/cash_settlement_model.dart`
*   `lib/models/price_log_model.dart`
*   `lib/models/profit_model.dart`

---

### **4. Database Layer (`lib/database/`)**
*   `lib/database/database_helper.dart`
    *   `_initDatabase()`: Creates/Opens SQLite DB file.
    *   `onCreate()`: Executes SQL scripts from `db_constants.dart`.
    *   **CRUD Operations:**
        *   `insertSupplier`, `getSuppliers`.
        *   `insertInboundWithProducts`: Uses a transaction to save the Inbound header and the list of Products atomically.
        *   `insertSale`, `updateProductStatus`.
        *   `insertUsedGold`, `updateUsedGoldStatus`.
        *   `insertGoldSettlement`, `insertCashSettlement`.
    *   **Aggregation Queries (For Dashboard):**
        *   `getTotalDebts()`: Joins Inbounds and Settlements.
        *   `get730PoolTotal()`: Sums weight from `UsedGoldPurchases` where status='In-Store'.

---

### **5. State Management (`lib/providers/`)**
Using Riverpod/Provider to bridge DB and UI.
*   `lib/providers/supplier_provider.dart`
    *   Manages the list of suppliers.
    *   Methods: `addSupplier`, `fetchSuppliers`.
*   `lib/providers/inventory_provider.dart`
    *   Manages Inbounds and Products.
    *   Methods: `createNewInbound`, `getAvailableProducts`, `getProductById`.
*   `lib/providers/sales_provider.dart`
    *   Manages Sales and Trade-ins.
    *   **Key Method:** `processTradeIn( ... )`. This encapsulates the Phase 2 logic (Insert Sale + Insert Used Gold + Calculate Cash).
*   `lib/providers/settlement_provider.dart`
    *   Manages Phase 3 (Pay Debt).
    *   Methods: `payGoldDebt`, `payCashDebt`.
    *   Logic to validate that Gold Debt != Cash Debt.
*   `lib/providers/dashboard_provider.dart`
    *   Holds state for the Home Screen.
    *   Methods: `refreshDashboardData()` which calls the DB aggregation queries.
*   `lib/providers/price_provider.dart`
    *   Manages daily gold prices (PriceLogs).

---

### **6. User Interface - Screens (`lib/screens/`)**
*   `lib/screens/main_wrapper.dart`
    *   Contains the `Scaffold` and `BottomNavigationBar`.
    *   Routes to the specific tab screens.

*   **Tab 1: Dashboard**
    *   `lib/screens/dashboard/dashboard_screen.dart`
        *   Displays metrics: Total Gold Debt, Total Cash Debt, Available 730 Pool.
        *   Visual charts or progress bars.

*   **Tab 2: Operations**
    *   `lib/screens/operations/inventory_list_screen.dart`: Shows all products.
    *   `lib/screens/operations/inbound_form_screen.dart`: Form to select supplier, input ManfBill, and dynamic list of products (Weight/Karat/Cost).
    *   `lib/screens/operations/sales_screen.dart`: Standard "Sell New Gold" form.
    *   `lib/screens/operations/trade_in_screen.dart`:
        *   Complex UI: Select New Gold (Top) -> Input Used Gold (Bottom) -> Show Net Cash Result.
    *   `lib/screens/operations/used_gold_ledger_screen.dart`: List of purchased 730 gold with toggle button for Status (In-Store/Sent).

*   **Tab 3: Suppliers**
    *   `lib/screens/suppliers/supplier_list_screen.dart`: List of all suppliers (Consecutive/Offer).
    *   `lib/screens/suppliers/supplier_detail_screen.dart`: Shows history, current balance, and buttons to "Pay Debt".
    *   `lib/screens/suppliers/settlement_form_screen.dart`:
        *   Tabs to switch between Gold Settlement (Inputs: Raw 730 Sent, Credited 750/705 Received) and Cash Settlement.

*   **Tab 4: Reports**
    *   `lib/screens/reports/profit_screen.dart`: Displays data from `Profit` table.
    *   `lib/screens/reports/price_log_screen.dart`: Form to add daily price and history list.

---

### **7. Reusable Widgets (`lib/widgets/`)**
*   `lib/widgets/custom_app_bar.dart`
*   `lib/widgets/product_card.dart` (Displays weight, karat, status).
*   `lib/widgets/metric_card.dart` (Used in Dashboard).
*   `lib/widgets/status_badge.dart` (Green for Available, Red for Sold, etc.).
*   `lib/widgets/loading_overlay.dart` (To show during DB writes).

---

### **Implementation Roadmap Steps**

1.  **Setup Core:** Create folder structure, add `pubspec` dependencies, setup `main.dart`.
2.  **Database Foundation:** Write `db_constants.dart` and `database_helper.dart`. Run the app once to create the DB file.
3.  **Models:** Create all files in `lib/models/`. Test a simple insert/query in `main.dart` to verify connection.
4.  **Basic Logic:** Create `lib/utils/calculations.dart` (math formulas) and `lib/utils/formatters.dart`.
5.  **Providers (Phase 1):** Build `supplier_provider` and `inventory_provider`. Create the UI for adding Suppliers and creating Inbounds.
6.  **Providers (Phase 2):** Build `sales_provider`. Create the Sales and Trade-in screens. *Test this thoroughly: ensure 730 gold is added to the pool.*
7.  **Providers (Phase 3):** Build `settlement_provider`. Create Supplier Detail and Settlement screens. *Test: Ensure sending 730 gold reduces the pool and clears debt.*
8.  **Final Polish:** Build Dashboard provider and screen. Add Price Logs and Profit screen. Apply final UI styling.