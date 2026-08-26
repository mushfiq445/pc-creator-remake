import '../services/pdf_service.dart';
import 'package:flutter/material.dart';
import '../models/order_item.dart';
import '../services/firestore_service.dart';
import '../utils/code_generator.dart';
import 'receipt_preview_screen.dart';

class OrderScreen extends StatefulWidget {
  final List<OrderItem> cart;
  const OrderScreen({super.key, required this.cart});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _extraFeeCtrl = TextEditingController(text: '0');
  final _deliveryFeeCtrl = TextEditingController(text: '0');
  final _firestore = FirestoreService();
  final _pdfService = PdfService();
  bool _generating = false;

  double get _itemsSubtotal =>
      widget.cart.fold(0, (sum, i) => sum + i.subtotal);

  double get _extraFee => double.tryParse(_extraFeeCtrl.text.trim()) ?? 0;
  double get _deliveryFee => double.tryParse(_deliveryFeeCtrl.text.trim()) ?? 0;
  double get _grandTotal => _itemsSubtotal + _extraFee + _deliveryFee;

  Future<void> _generateReceipt() async {
    if (widget.cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('প্রথমে অন্তত একটি পণ্য যোগ করুন।')));
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _generating = true);
    try {
      final order = OrderData(
        receiptNo: generateReceiptNumber(),
        date: DateTime.now(),
        customerName: _nameCtrl.text.trim(),
        customerAddress: _addressCtrl.text.trim(),
        customerPhone: _phoneCtrl.text.trim(),
        items: widget.cart,
        extraFee: _extraFee,
        deliveryFee: _deliveryFee,
      );

      // No separate customer document is created here - the order itself
      // stores name/address/phone, and the Customers screen groups orders
      // by phone directly (see models/customer_group.dart). That's one
      // fewer Firestore write per checkout and one fewer collection to
      // keep in sync, which also means less work for the app on
      // low-end/low-RAM devices.
      await _firestore.saveOrder(order, '');

      final doc = await _pdfService.buildReceipt(order);
      await _pdfService.saveReceiptToDevice(doc, order.receiptNo);

      if (mounted) {
        widget.cart.clear();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => ReceiptPreviewScreen(
                  pdfDoc: doc, receiptNo: order.receiptNo)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('রসিদ তৈরি ব্যর্থ হয়েছে: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _extraFeeCtrl.dispose();
    _deliveryFeeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('অর্ডার ও রসিদ')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('অর্ডারের পণ্যসমূহ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            if (widget.cart.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                    'এখনো কোনো আইটেম নেই। ফিরে গিয়ে কোনো পণ্যের কার্ট আইকনে ট্যাপ করুন।'),
              )
            else
              ...widget.cart.map((item) => Card(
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
                                widget.cart.remove(item);
                              }
                            }),
                          ),
                          Text('${item.quantity}'),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => setState(() => item.quantity++),
                          ),
                        ],
                      ),
                    ),
                  )),
            const Divider(),

            // ---------- Manual Fees ----------
            const Text('অতিরিক্ত চার্জ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _extraFeeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'অতিরিক্ত ফি',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty)
                        return null; // optional, defaults to 0
                      if (double.tryParse(v.trim()) == null)
                        return 'সঠিক সংখ্যা লিখুন';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _deliveryFeeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ডেলিভারি ফি',
                      prefixText: '৳ ',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      if (double.tryParse(v.trim()) == null)
                        return 'সঠিক সংখ্যা লিখুন';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ---------- Bill Summary ----------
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
            const Text('গ্রাহকের বিবরণ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'গ্রাহকের নাম',
                        border: OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'গ্রাহকের নাম লিখুন'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(
                        labelText: 'ঠিকানা', border: OutlineInputBorder()),
                    maxLines: 2,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'ঠিকানা লিখুন' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(
                        labelText: 'ফোন নম্বর', border: OutlineInputBorder()),
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'ফোন নম্বর লিখুন'
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _generating ? null : _generateReceipt,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown.shade800),
                icon: _generating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf, color: Colors.white),
                label: Text(_generating ? 'তৈরি হচ্ছে...' : 'রসিদ তৈরি করুন',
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
