import os

content = """import 'package:flutter/material.dart';
import '../services/database_helper.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Map<String, double> summary = {};

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    final transactions = await DatabaseHelper.instance.getAllTransactions();
    final parties = await DatabaseHelper.instance.getAllParties();

    double totalSales = 0;
    double totalExpenses = 0;
    double totalReceivables = 0;
    double totalPayables = 0;

    for (var t in transactions) {
      if (t.type == 'sale') totalSales += t.amount;
      if (t.type == 'expense') totalExpenses += t.amount;
    }

    for (var p in parties) {
      if (p.balance > 0) totalReceivables += p.balance;
      if (p.balance < 0) totalPayables += p.balance.abs();
    }

    setState(() {
      summary = {
        'sales': totalSales,
        'expenses': totalExpenses,
        'receivables': totalReceivables,
        'payables': totalPayables,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('রিপোর্টস'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSummary,
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSummary,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildReportTile(
              context,
              title: 'সেলস রিপোর্ট (Sales Report)',
              subtitle: 'সর্বমোট বিক্রি: ৳${summary['sales']?.toStringAsFixed(2) ?? '0.00'}',
              icon: Icons.storefront,
              color: const Color(0xFF50C878),
            ),
            const SizedBox(height: 12),
            _buildReportTile(
              context,
              title: 'ডে বুক (Day Book)',
              subtitle: 'আজকের সকল লেনদেনের বিস্তারিত',
              icon: Icons.menu_book,
              color: Colors.blue,
            ),
            const SizedBox(height: 12),
            _buildReportTile(
              context,
              title: 'পার্টি স্টেটমেন্ট (Party Statement)',
              subtitle: 'মোট পাবো: ৳${summary['receivables']?.toStringAsFixed(2) ?? '0.00'}\\nমোট দিবো: ৳${summary['payables']?.toStringAsFixed(2) ?? '0.00'}',
              icon: Icons.people_outline,
              color: Colors.purple,
            ),
            const SizedBox(height: 12),
            _buildReportTile(
              context,
              title: 'লাভ-ক্ষতি (Profit & Loss)',
              subtitle: 'মোট বিক্রি: ৳${summary['sales']?.toStringAsFixed(2) ?? '0.00'}\\nমোট খরচ: ৳${summary['expenses']?.toStringAsFixed(2) ?? '0.00'}',
              icon: Icons.pie_chart_outline,
              color: Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportTile(BuildContext context, {required String title, required String subtitle, required IconData icon, required Color color}) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey, height: 1.5)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title - বিস্তারিত রিপোর্ট শীঘ্রই আসছে')),
          );
        },
      ),
    );
  }
}
"""

with open('/app/lib/screens/reports_screen.dart', 'w') as f:
    f.write(content)
