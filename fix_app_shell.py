with open('/app/lib/screens/app_shell.dart', 'r') as f:
    content = f.read()

new_content = """import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'product_list_screen.dart'; // Inventory
import 'customers_list_screen.dart'; // Party
import 'reports_screen.dart'; // For Transactions/Reports
import 'more_options_screen.dart'; // More

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(), // হোম (Home)
    const ReportsScreen(), // লেনদেন (Transactions)
    const CustomersListScreen(), // পার্টি (Party)
    const ProductListScreen(), // ইনভেন্টরি (Inventory)
    const MoreOptionsScreen(), // আরো (More)
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF50C878), // Emerald Green
          unselectedItemColor: Colors.grey.shade400,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'হোম',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'লেনদেন',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'পার্টি',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'ইনভেন্টরি',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view),
              activeIcon: Icon(Icons.grid_view_rounded),
              label: 'আরো',
            ),
          ],
        ),
      ),
    );
  }
}
"""

with open('/app/lib/screens/app_shell.dart', 'w') as f:
    f.write(new_content)
