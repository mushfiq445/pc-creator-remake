import 'package:flutter/material.dart';
import '../models/order_item.dart';
import '../models/order_record.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';

/// Lets staff correct a mistake on an already-saved, still-active order:
/// change item quantities, drop an item entirely, or adjust the manual
/// fees. Stock is reconciled automatically - FirestoreService.updateOrder
/// computes the quantity DELTA per product and restocks (or further
/// deducts) exactly that amount, so inventory always stays correct no
/// matter how many times an order is edited.
class OrderEditScreen extends StatefulWidget {
  final OrderRecord order;
  const OrderEditScreen({super.key, required this.order});

  @override
  State<OrderEditScreen> createState() => _OrderEditScreenState();
}

class _OrderEditScreenState extends State<OrderEditScreen> {
  late List<OrderItem> _items;
  late final TextEditingController _extraFeeCtrl;
  late final TextEditingController _deliveryFeeCtrl;
  final _firestore = FirestoreService();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Rebuild lightweight Product stand-ins from the order's saved line
    // items - we only need id/code/name/price for the diff-and-restock
    // logic, not the product's live stock/category/etc.
    _items = widget.order.items
        .map((li) => OrderItem(
              product: Product(
                id: li.productId,
                code: li.code,
                name: li.name,
                price: li.price,
                description: '',
                imageBase64: '',
                stockQuantity: 1,
                createdAt: widget.order.date.toIso8601String(),
              ),
              quantity: li.quantity,
            ))
        .toList();
    _extraFeeCtrl =
        TextEditingController(text: widget.order.extraFee.toStringAsFixed(2));
    _deliveryFeeCtrl = TextEditingController(
        text: widget.order.deliveryFee.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _extraFeeCtrl.dispose();
    _deliveryFeeCtrl.dispose();
    super.dispose();
  }

  double get _itemsSubtotal => _items.fold(0, (sum, i) => sum + i.subtotal);
  double get _extraFee => double.tryParse(_extraFeeCtrl.text.trim()) ?? 0;
  double get _deliveryFee => double.tryParse(_deliveryFeeCtrl.text.trim()) ?? 0;
  double get _grandTotal => _itemsSubtotal + _extraFee + _deliveryFee;

  Future<void> _save() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'অর্ডারে অন্তত একটি পণ্য থাকতে হবে। বাদ দিতে চাইলে অর্ডারটি বাতিল করুন।')));
      return;
    }
    setState(() => _saving = true);
    try {
      await _firestore.updateOrder(
        orderId: widget.order.id,
        newItems: _items,
        extraFee: _extraFee,
        deliveryFee: _deliveryFee,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('অর্ডার সম্পাদিত হয়েছে এবং স্টক হালনাগাদ হয়েছে।')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('ত্রুটি: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('অর্ডার সম্পাদনা #${widget.order.receiptNo}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('পণ্যসমূহ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            ..._items.map((item) => Card(
                  child: ListTile(
                    title: Text(item.product.name),
                    subtitle: Text(
                        'কোড: ${item.product.code} · ৳${item.product.price.toStringAsFixed(2)} প্রতিটি'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => setState(() {
                            if (item.quantity > 1) {
                              item.quantity--;
                            } else {
                              _items.remove(item);
                            }
                          }),
                        ),
                        Text('${item.quantity}'),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => setState(() => item.quantity++),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent),
                          tooltip: 'আইটেমটি বাদ দিন',
                          onPressed: () => setState(() => _items.remove(item)),
                        ),
                      ],
                    ),
                  ),
                )),
            const Divider(),
            const Text('অতিরিক্ত চার্জ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _extraFeeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'অতিরিক্ত ফি',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _deliveryFeeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ডেলিভারি ফি',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.brown.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _summaryRow('পণ্যের মোট', _itemsSubtotal),
                  _summaryRow('অতিরিক্ত ফি', _extraFee),
                  _summaryRow('ডেলিভারি ফি', _deliveryFee),
                  const Divider(),
                  _summaryRow('সর্বমোট', _grandTotal, bold: true),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown.shade800),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save, color: Colors.white),
                label: Text(
                    _saving ? 'সংরক্ষণ হচ্ছে...' : 'পরিবর্তন সংরক্ষণ করুন',
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, double value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text('৳${value.toStringAsFixed(2)}', style: style),
        ],
      ),
    );
  }
}
