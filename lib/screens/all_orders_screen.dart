import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/order_record.dart';
import '../services/firestore_service.dart';
import '../utils/bd_time.dart';
import 'order_edit_screen.dart';

enum _OrderFilter { all, active, cancelled }

/// Flat view of every order in the shop, regardless of customer -
/// reachable from the dashboard's three-dot menu ("All Orders"). For a
/// single customer's history, see CustomerGroupDetailScreen instead;
/// this screen is for a shop-wide overview/search.
class AllOrdersScreen extends StatefulWidget {
  const AllOrdersScreen({super.key});

  @override
  State<AllOrdersScreen> createState() => _AllOrdersScreenState();
}

class _AllOrdersScreenState extends State<AllOrdersScreen> {
  final _firestore = FirestoreService();
  final _currency = NumberFormat.currency(symbol: '৳', decimalDigits: 2);
  final _searchCtrl = TextEditingController();
  String _query = '';
  _OrderFilter _filter = _OrderFilter.all;

  // Cached once - the search field's onChanged calls setState() on every
  // keystroke, and re-evaluating _firestore.streamAllOrders() inline in
  // build() would resubscribe to Firestore (and briefly flash back to
  // the loading state) on every single keystroke.
  late final Stream<List<OrderRecord>> _ordersStream =
      _firestore.streamAllOrders();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<OrderRecord> _applyFilters(List<OrderRecord> all) {
    var list = all;
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      list = list
          .where((o) =>
              o.receiptNo.toLowerCase().contains(q) ||
              o.customerName.toLowerCase().contains(q) ||
              o.customerPhone.toLowerCase().contains(q))
          .toList();
    }
    switch (_filter) {
      case _OrderFilter.active:
        return list.where((o) => !o.isCancelled).toList();
      case _OrderFilter.cancelled:
        return list.where((o) => o.isCancelled).toList();
      case _OrderFilter.all:
        return list;
    }
  }

  Future<void> _confirmCancel(OrderRecord order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('অর্ডার বাতিল করবেন?'),
        content: const Text(
            'অর্ডারটি বাতিল হিসেবে চিহ্নিত হবে এবং পণ্যগুলো আবার স্টকে যোগ হবে। এটি মোছা হবে না।'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('না')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('হ্যাঁ, বাতিল করুন',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _firestore.cancelOrder(order.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'অর্ডারটি বাতিল করা হয়েছে এবং স্টক ফেরত দেওয়া হয়েছে।')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('ত্রুটি: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('সকল অর্ডার / All Orders')),
      body: StreamBuilder<List<OrderRecord>>(
        stream: _ordersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('ত্রুটি: ${snapshot.error}'));
          }

          final all = snapshot.data ?? [];
          final filtered = _applyFilters(all);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'রসিদ নম্বর, নাম বা ফোন দিয়ে খুঁজুন...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _filterChip('সব', _OrderFilter.all),
                    const SizedBox(width: 8),
                    _filterChip('সক্রিয়', _OrderFilter.active),
                    const SizedBox(width: 8),
                    _filterChip('বাতিল', _OrderFilter.cancelled),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('কোনো অর্ডার পাওয়া যায়নি।'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) => _OrderTile(
                          order: filtered[index],
                          currency: _currency,
                          onCancel: () => _confirmCancel(filtered[index]),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, _OrderFilter value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: Colors.brown.shade200,
    );
  }
}

class _OrderTile extends StatelessWidget {
  final OrderRecord order;
  final NumberFormat currency;
  final VoidCallback onCancel;

  const _OrderTile(
      {required this.order, required this.currency, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final cancelled = order.isCancelled;
    return Card(
      color: cancelled ? Colors.grey.shade100 : null,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: ExpansionTile(
        title: Row(
          children: [
            Expanded(
              child: Text(
                'রসিদ #${order.receiptNo} · ${order.customerName.isEmpty ? 'অজানা গ্রাহক' : order.customerName}',
                style: TextStyle(
                  decoration: cancelled ? TextDecoration.lineThrough : null,
                  color: cancelled ? Colors.grey.shade600 : null,
                ),
              ),
            ),
            if (cancelled)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text('বাতিল',
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
              ),
          ],
        ),
        subtitle: Text('${order.customerPhone}\n${BdTime.format(order.date)}'),
        trailing: Text(
          currency.format(order.total),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: cancelled ? TextDecoration.lineThrough : null,
            color: cancelled ? Colors.grey.shade600 : null,
          ),
        ),
        children: [
          ...order.items.map((i) => ListTile(
                dense: true,
                title: Text(i.name),
                subtitle: Text('${i.quantity} x ${currency.format(i.price)}'),
                trailing: Text(currency.format(i.subtotal)),
              )),
          if (order.extraFee > 0)
            ListTile(
                dense: true,
                title: const Text('অতিরিক্ত ফি'),
                trailing: Text(currency.format(order.extraFee))),
          if (order.deliveryFee > 0)
            ListTile(
                dense: true,
                title: const Text('ডেলিভারি ফি'),
                trailing: Text(currency.format(order.deliveryFee))),
          if (!cancelled)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OrderEditScreen(order: order)),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('সম্পাদনা'),
                  ),
                  TextButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined,
                        size: 18, color: Colors.red),
                    label: const Text('বাতিল করুন',
                        style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
