import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gsmanagment/screens/dev/dev_screen.dart';

import 'dashboard/dashboard_screen.dart';
import 'operations/operations_screen.dart';
import 'reports/inventory_report_screen.dart';
import 'reports/price_log_screen.dart';
import 'reports/profit_screen.dart';
import 'reports/selling_logs.dart';
import 'suppliers/suppliers_screen.dart';

// Import Placeholder Screens (We will build these fully in the next steps)
// For now, we define them at the bottom of this file to keep it runnable.

class MainWrapper extends ConsumerStatefulWidget {
  const MainWrapper({super.key});

  @override
  ConsumerState<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends ConsumerState<MainWrapper> {
  int _selectedIndex = 0;

  // List of Screens to display based on tab selection
  final List<Widget> _screens = const [
    DashboardScreen(),
    OperationsScreen(),
    SuppliersScreen(),
    PriceLogsScreen(),
    DevScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gold Store Management'),
        centerTitle: true,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Sidebar Header
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Color(0xFFD4AF37), // Gold Color
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Icon(Icons.monetization_on, color: Colors.white, size: 40),
                  SizedBox(height: 10),
                  Text(
                    'Gold Store',
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Management System',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),

            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Profit Report'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfitScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_money),
              title: const Text('Selling Report'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SellingLogsScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.inventory),
              title: const Text('Inventory Reports'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const InventoryReportScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.developer_board),
              title: const Text('Development Tools'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const DevScreen()),
                );
              },
            ),
          ],
        ),
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: const Color(0xFFD4AF37), // Gold
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
            label: 'Operations',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Suppliers',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}
