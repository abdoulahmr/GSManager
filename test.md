# Gold Store Management System - Test Plan

## Test Data & Constants
*   **Karat Constants:** New (750, 705), Used (730).
*   **Supplier ID 1:** "Gold Supplier A" (Consecutive)
*   **Supplier ID 2:** "Quick Gold Ltd" (Offer)

---

## Phase 0: Utilities & Configuration

### TC-001: Price Log Entry
**Scenario:** Owner updates the daily gold price for calculation purposes.
**Steps:**
1.  Navigate to Reports > Price Logs.
2.  Click "+".
3.  Enter Date: `2023-10-25`.
4.  Enter Karat: `750`.
5.  Enter Price: `60.00`.
6.  Save.
**Expected Result:**
*   SnackBar "Price Log Saved".
*   List shows entry: `750 | $60.00 | 2023-10-25`.

### TC-002: Gold Conversion Calculation (730 to 750)
**Scenario:** Verify the math utility for sending used gold.
**Input Data:**
*   Raw Weight (730k): `100.0` g
*   Target Karat: `750`
**Calculation Formula:** `(100 * 730) / 750`
**Expected Result:**
*   Credited Weight: `97.333` g

---

## Phase 1: Get Supply (Inventory)

### TC-003: Create New Supplier
**Scenario:** Owner adds a new source for gold.
**Steps:**
1.  Navigate to Suppliers > Add (+).
2.  Name: `Gold Supplier A`.
3.  Phone: `555-0100`.
4.  Type: `Consecutive`.
5.  Save.
**Expected Result:**
*   Supplier appears in list with "Consecutive" badge.

### TC-004: Create Inbound Shipment (Multiple Products)
**Scenario:** Owner receives a shipment.
**Preconditions:** TC-003 completed.
**Input Data:**
*   Supplier: `Gold Supplier A`.
*   Manf Bill: `100.00` (Cash Debt generated).
*   **Product 1:** Name: "Ring A", Weight: `10.0`g, Karat: `750`, Cost: `20.00`.
*   **Product 2:** Name: "Necklace B", Weight: `20.0`g, Karat: `750`, Cost: `40.00`.
**Steps:**
1.  Navigate to Operations > New Inbound.
2.  Fill details and add products.
3.  Save.
**Expected Result:**
*   Dashboard > Total Gold Debt increases by `30.0` g (10+20).
*   Dashboard > Total Cash Debt increases by `100.00`.
*   Inventory List shows both products as "Available".

---

## Phase 2: Buy & Sell

### TC-005: Standard Sale (Full Payment)
**Scenario:** Customer buys a product with cash.
**Preconditions:** TC-004 completed.
**Input Data:**
*   Product: "Ring A" (10g @ 750k).
*   Customer: "John Doe".
*   Price/Gram: `60.00`.
*   Total Amount: `600.00` (10 * 60).
*   Amount Paid: `600.00`.
**Steps:**
1.  Navigate to Operations > Sell Gold.
2.  Select "Ring A".
3.  Enter Price `60`.
4.  Enter Paid `600`.
5.  Save.
**Expected Result:**
*   Product "Ring A" status changes to `Sold`.
*   Sales Ledger shows transaction.
*   Balance: `0.00`.

### TC-006: Standard Sale (Multi-Payment)
**Scenario:** Customer buys product, pays partial.
**Input Data:**
*   Product: "Necklace B" (20g).
*   Price/Gram: `60.00`. Total: `1200.00`.
*   Amount Paid: `200.00`.
**Steps:**
1.  Navigate to Operations > Sell Gold.
2.  Select "Necklace B".
3.  Enter Price `60`.
4.  Enter Paid `200`.
5.  Save.
**Expected Result:**
*   Product "Necklace B" status changes to `Multi-Payment`.
*   Balance recorded as `1000.00`.

### TC-007: Buy Used Gold Only
**Scenario:** Customer walks in selling old jewelry. No new sale involved.
**Input Data:**
*   Seller: "Jane Smith".
*   Weight: `50.0` g (730k).
*   Price/Gram: `50.00`.
*   Total Payable: `2500.00`.
**Steps:**
1.  Navigate to Operations > Buy Used Gold.
2.  Enter details.
3.  Save.
**Expected Result:**
*   730 Pool Ledger shows entry for `50.0`g.
*   Dashboard > Available 730 Pool increases by `50.0` g.

### TC-008: Trade-In (Customer Owes Money)
**Scenario:** Customer buys new gold and gives old gold, but old value < new value.
**Preconditions:** TC-004 completed (Inventory available).
**Input Data:**
*   New Gold: "Ring A" equivalent (10g).
*   New Price: `60.00/g` -> Total `600.00`.
*   Used Gold: `5.0`g (730k).
*   Used Price: `50.00/g` -> Value `250.00`.
*   Cash Paid: `0.00`.
**Calculation:**
*   Net Total: `600.00` - `250.00` = `350.00`.
**Steps:**
1.  Navigate to Operations > Trade-In.
2.  Select New Gold product.
3.  Enter Used Gold weight/price.
4.  Save.
**Expected Result:**
*   New Product status -> `Sold`.
*   730 Pool Ledger adds `5.0`g entry.
*   Sale record shows Total `350.00`, Paid `0.00`, Balance `350.00` (Customer owes store).

### TC-009: Trade-In (Store Owes Money)
**Scenario:** Customer gives high-value old gold, takes cheap new gold.
**Input Data:**
*   New Gold (5g @ `60.00`) = `300.00`.
*   Used Gold (10g @ `50.00`) = `500.00`.
*   Net Total: `300.00` - `500.00` = `-200.00`.
**Steps:**
1.  Enter Trade-In details.
2.  Save.
**Expected Result:**
*   New Product status -> `Sold`.
*   Sale record shows Total `-200.00` (Negative balance means Store pays Customer).
*   Cash Paid input should allow `0` if store gives cash back later, or store can input `200` now.

---

## Phase 3: Ledger Management

### TC-010: Update Used Gold Status
**Scenario:** Owner sends used gold physically to supplier.
**Preconditions:** TC-007 or TC-008 completed (Pool has items).
**Steps:**
1.  Navigate to Operations > 730 Pool Ledger.
2.  Tap item from TC-007 (50g).
3.  Tap "Upload/Arrow" icon.
4.  Confirm "Send to Supplier".
**Expected Result:**
*   Item Status changes from `In-Store` to `SentToSupplier`.
*   Dashboard > Available 730 Pool decreases by `50.0`g.

---

## Phase 4: Pay Debt (Settlements)

### TC-011: Pay Gold Debt (730 to 750)
**Scenario:** Settling gold debt using the 730 pool (TC-010).
**Preconditions:**
*   Supplier Debt: `30.0`g (from TC-004).
*   Pool Available: `50.0`g (from TC-007).
**Input Data:**
*   Raw Weight Sent: `50.0`g.
*   Target Karat: `750`.
*   Credited Weight: `48.666`g (Calc: (50*730)/750).
**Steps:**
1.  Navigate to Suppliers > Select Supplier > Gold Debt Card.
2.  Enter details.
3.  Save.
**Expected Result:**
*   Dashboard > Supplier Gold Debt decreases.
*   Remaining Gold Debt: `30.0` - `48.666` = `0.0` (Debt cleared with `18.666` overpayment).

### TC-012: Pay Cash Debt (Manufacturing Bill)
**Scenario:** Paying the supplier for manufacturing work.
**Preconditions:** TC-004 completed.
**Input Data:**
*   Invoice: The Inbound from TC-004 (Bill `100.00`).
*   Amount Paying: `100.00`.
**Steps:**
1.  Navigate to Suppliers > Select Supplier > Cash Debt Card.
2.  Select Invoice.
3.  Enter Amount `100.00`.
4.  Save.
**Expected Result:**
*   Dashboard > Total Cash Debt decreases to `0.00`.
*   Supplier Cash Debt card shows `Clear`.

---

## Dashboard & Aggregation Checks

### TC-013: Dashboard Accuracy
**Scenario:** Verify totals match individual transactions.
**Data Checks:**
1.  **Total Gold Debt:**
    *   Inbound (TC-004): +30.0g
    *   Settlement (TC-011): -48.666g
    *   **Expected:** 0 (Cleared).
2.  **Total Cash Debt:**
    *   Inbound (TC-004): +100.00
    *   Settlement (TC-012): -100.00
    *   **Expected:** 0 (Cleared).
3.  **730 Pool:**
    *   Purchase (TC-007): +50.0g
    *   Purchase (TC-008): +5.0g
    *   Status Update (TC-010): -50.0g
    *   **Expected:** 5.0g (Available).

---