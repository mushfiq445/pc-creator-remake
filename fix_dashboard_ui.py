content = """import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/database_helper.dart';
import '../models/app_transaction.dart';
import 'package:intl/intl.dart';
import 'quick_entry_screen.dart';
import 'reports_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double _totalSales = 0;
  double _totalPurchases = 0;
  double _totalExpenses = 0;
  double _totalReceivables = 0;
  double _totalPayables = 0;
  double _totalBalance = 0;

  List<AppTransaction> _transactions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final transactions = await DatabaseHelper.instance.getAllTransactions();
    final parties = await DatabaseHelper.instance.getAllParties();

    double receivables = 0;
    double payables = 0;
    for (var party in parties) {
      if (party.balance > 0) {
        receivables += party.balance;
      } else if (party.balance < 0) {
        payables += party.balance.abs();
      }
    }

    double sales = 0;
    double purchases = 0;
    double expenses = 0;
    double balance = 0;

    for (var t in transactions) {
      if (t.type == 'sale') {
        sales += t.amount;
        balance += t.amount;
      } else if (t.type == 'purchase') {
        purchases += t.amount;
        balance -= t.amount;
      } else if (t.type == 'expense') {
        expenses += t.amount;
        balance -= t.amount;
      } else if (t.type == 'payment_in' || t.type == 'other_income') {
        balance += t.amount;
      } else if (t.type == 'payment_out') {
        balance -= t.amount;
      }
    }

    setState(() {
      _transactions = transactions;
      _totalReceivables = receivables;
      _totalPayables = payables;
      _totalSales = sales;
      _totalPurchases = purchases;
      _totalExpenses = expenses;
      _totalBalance = balance;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF50C878).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.storefront, color: Color(0xFF50C878)),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NAZAH Jewelry ▾',
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'ফ্রি প্ল্যান',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black87),
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Summary Cards (2 Columns)
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard('পাওনা', _totalReceivables, const Color(0xFF50C878), Icons.arrow_downward),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryCard('বকেয়া', _totalPayables, Colors.redAccent, Icons.arrow_upward),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildSmallSummaryCard('বিক্রয়', _totalSales, Colors.black87),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSmallSummaryCard('ক্রয়', _totalPurchases, Colors.black87),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSmallSummaryCard('খরচ', _totalExpenses, Colors.black87),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('মোট ব্যালেন্স (Cash/Bank)', style: TextStyle(fontSize: 14, color: Colors.black54)),
                    Text('৳${_totalBalance.toStringAsFixed(0)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF50C878))),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 2. Profile Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF50C878), Color(0xFF38A169)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('আপনার প্রোফাইল সম্পূর্ণ করুন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(height: 4),
                          Text('ব্যবসার লোগো ও ঠিকানা যোগ করুন', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: 0.3,
                          backgroundColor: Colors.white.withOpacity(0.3),
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                        const Text('30%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 3. Shortcuts Grid
              const Text('শর্টকাট', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: [
                  _buildShortcutIcon(context, 'পার্টি যোগ', Icons.person_add_alt_1),
                  _buildShortcutIcon(context, 'ইনভয়েস', Icons.receipt_long),
                  _buildShortcutIcon(context, 'পেমেন্ট ইন', Icons.download),
                  _buildShortcutIcon(context, 'পেমেন্ট আউট', Icons.upload),
                  _buildShortcutIcon(context, 'ক্রয়', Icons.shopping_cart_outlined),
                  _buildShortcutIcon(context, 'আইটেম যোগ', Icons.add_box_outlined),
                  _buildShortcutIcon(context, 'খরচ', Icons.account_balance_wallet_outlined),
                  _buildShortcutIcon(context, 'নোট', Icons.note_alt_outlined),
                ],
              ),
              const SizedBox(height: 24),

              // 4. Explore Section
              const Text('এক্সপ্লোর করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildExploreCard(
                      context,
                      title: 'দ্রুত এন্ট্রি',
                      subtitle: 'ক্যালকুলেটর দিয়ে এন্ট্রি',
                      icon: Icons.calculate_outlined,
                      color: Colors.blue,
                      onTap: () {
                         Navigator.push(context, MaterialPageRoute(builder: (_) => const QuickEntryScreen()));
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildExploreCard(
                      context,
                      title: 'রিপোর্ট দেখুন',
                      subtitle: 'আয়-ব্যয়ের বিস্তারিত',
                      icon: Icons.bar_chart,
                      color: Colors.orange,
                      onTap: () {
                         Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildExploreCard(
                      context,
                      title: 'কুইক POS',
                      subtitle: 'বারকোড স্ক্যানিং',
                      icon: Icons.qr_code_scanner,
                      color: Colors.purple,
                      onTap: () {
                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('POS শীঘ্রই আসছে')));
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 5. Cashflow Chart
              _buildChartCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, double amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, color: Colors.black54)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '৳${amount.toStringAsFixed(0)}',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallSummaryCard(String title, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          Text(
            '৳${amount.toStringAsFixed(0)}',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutIcon(BuildContext context, String label, IconData icon) {
    return InkWell(
      onTap: () {
          if (label == 'পার্টি যোগ') {
             // Navigation logic for party add
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('পার্টি যোগ করুন')));
          } else {
             Navigator.push(context, MaterialPageRoute(builder: (_) => const QuickEntryScreen()));
          }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF50C878).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF50C878), size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.black87),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildExploreCard(BuildContext context, {required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ক্যাশফ্লো (গত ৭ দিন)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                         if (value % 1 != 0) return const SizedBox.shrink();
                         return Padding(
                           padding: const EdgeInsets.only(top: 8.0),
                           child: Text(
                             _getDayLabel(value.toInt()),
                             style: const TextStyle(color: Colors.black54, fontSize: 10),
                           ),
                         );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: _getLineChartData(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem('টাকা ইন', const Color(0xFF50C878)),
              const SizedBox(width: 16),
              _buildLegendItem('টাকা আউট', Colors.redAccent),
            ],
          )
        ],
      ),
    );
  }

  List<LineChartBarData> _getLineChartData() {
     final dailyData = _getDailyData();
     List<FlSpot> inSpots = [];
     List<FlSpot> outSpots = [];

     for (int i = 0; i < 7; i++) {
         inSpots.add(FlSpot(i.toDouble(), dailyData[i]['in']!));
         outSpots.add(FlSpot(i.toDouble(), dailyData[i]['out']!));
     }

     return [
        LineChartBarData(
            spots: inSpots,
            isCurved: true,
            color: const Color(0xFF50C878),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: const Color(0xFF50C878).withOpacity(0.1)),
        ),
        LineChartBarData(
            spots: outSpots,
            isCurved: true,
            color: Colors.redAccent,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: Colors.redAccent.withOpacity(0.1)),
        ),
     ];
  }

  List<Map<String, double>> _getDailyData() {
    final now = DateTime.now();
    List<Map<String, double>> dailyData = List.generate(7, (_) => {'in': 0.0, 'out': 0.0});

    for (var t in _transactions) {
      final tDate = DateTime.parse(t.date);
      final difference = now.difference(tDate).inDays;

      if (difference >= 0 && difference < 7) {
        int index = 6 - difference;
        if (t.type == 'sale' || t.type == 'payment_in' || t.type == 'other_income') {
          dailyData[index]['in'] = dailyData[index]['in']! + t.amount;
        } else if (t.type == 'purchase' || t.type == 'payment_out' || t.type == 'expense') {
          dailyData[index]['out'] = dailyData[index]['out']! + t.amount;
        }
      }
    }
    return dailyData;
  }

  String _getDayLabel(int index) {
    final now = DateTime.now();
    final day = now.subtract(Duration(days: 6 - index));
    return DateFormat('E').format(day);
  }

  Widget _buildLegendItem(String label, Color color) {
      return Row(
          children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 12)),
          ],
      );
  }
}
"""

with open('/app/lib/screens/dashboard_screen.dart', 'w') as f:
    f.write(content)
