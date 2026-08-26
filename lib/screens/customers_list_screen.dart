import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/app_state.dart';
import 'customer_detail_screen.dart'; // We will refactor this later to support CustomerLedger

class CustomersListScreen extends StatefulWidget {
  const CustomersListScreen({super.key});

  @override
  State<CustomersListScreen> createState() => _CustomersListScreenState();
}

class _CustomersListScreenState extends State<CustomersListScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '৳', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Directory'),
      ),
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          if (appState.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          var ledgers = appState.ledgers;
          if (_searchQuery.isNotEmpty) {
            final query = _searchQuery.toLowerCase();
            ledgers = ledgers
                .where((l) =>
                    l.customerName.toLowerCase().contains(query) ||
                    l.phone.contains(query))
                .toList();
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search by name or phone...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
              ),
              Expanded(
                child: ledgers.isEmpty
                    ? const Center(child: Text('No customers found.'))
                    : ListView.builder(
                        itemCount: ledgers.length,
                        itemBuilder: (context, index) {
                          final ledger = ledgers[index];
                          final balance = ledger.balanceRemaining;
                          final hasDue = balance > 0;

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.5),
                                child: Text(
                                  ledger.customerName.isNotEmpty
                                      ? ledger.customerName[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                ),
                              ),
                              title: Text(ledger.customerName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(ledger.phone),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    currency.format(balance),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: hasDue
                                          ? Theme.of(context)
                                              .colorScheme
                                              .secondary
                                          : Colors.green,
                                    ),
                                  ),
                                  Text(
                                    hasDue ? 'Due' : 'Settled',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: hasDue
                                          ? Theme.of(context)
                                              .colorScheme
                                              .secondary
                                          : Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                              onTap: () {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => CustomerDetailScreen(
                                            ledger: ledger)));
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
