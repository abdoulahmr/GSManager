import 'package:flutter/material.dart';

import 'buy_used_gold_screen.dart';
import 'inbound_form_screen.dart';
import 'inventory_list_screen.dart';
import 'sales_screen.dart';
import 'trade_in_screen.dart';
import 'used_gold_ledger_screen.dart';

// Note: We will import the actual screens here as we build them in the next steps.
// For now, we will navigate to simple placeholders or show a SnackBar to indicate functionality.

class OperationsScreen extends StatelessWidget {
  const OperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16.0),
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
        children: [
          _buildMenuCard(
            context,
            title: 'New Inbound',
            icon: Icons.local_shipping,
            color: Colors.blue,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const InboundFormScreen()),
              );
            },
          ),
          _buildMenuCard(
            context,
            title: 'Sell Gold',
            icon: Icons.point_of_sale,
            color: Colors.green,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SalesScreen()),
              );
            },
          ),
          _buildMenuCard(
            context,
            title: 'Trade-In',
            subtitle: 'Exchange Old for New',
            icon: Icons.swap_horiz,
            color: Colors.deepOrange,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TradeInScreen()),
              );
            },
          ),
          _buildMenuCard(
            context,
            title: 'Buy Used Gold',
            icon: Icons.add_shopping_cart,
            color: Colors.purple,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BuyUsedGoldScreen()),
              );
            },
          ),
          _buildMenuCard(
            context,
            title: '730 Pool Ledger',
            subtitle: 'View Used Gold Inventory',
            icon: Icons.list_alt,
            color: Colors.teal,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const UsedGoldLedgerScreen()),
              );
            },
          ),
          _buildMenuCard(
            context,
            title: 'Inventory List',
            subtitle: 'View All Products',
            icon: Icons.inventory,
            color: Colors.grey,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const InventoryListScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    String? subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 4,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withOpacity(0.3), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}