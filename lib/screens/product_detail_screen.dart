import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';
import '../utils/product_categories.dart';

/// Product Detail / Edit ("sub-profile") screen.
///
/// Opened by tapping a product in the product list. Shows the product's
/// name, price, category, and description in editable fields at all
/// times (no separate "view" vs "edit" mode - the description in
/// particular is always visible and editable, per spec). Saving writes
/// the changed fields directly to the product's existing Firestore
/// 'products' document.
class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestore = FirestoreService();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _descCtrl;
  late String _category;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.product.name);
    _priceCtrl =
        TextEditingController(text: widget.product.price.toStringAsFixed(2));
    _descCtrl = TextEditingController(text: widget.product.description);
    // Guard against a legacy/unmapped category value that isn't in our
    // known list - fall back to 'Other' so the dropdown always has a
    // valid selected value.
    _category = ProductCategories.values.contains(widget.product.category)
        ? widget.product.category
        : 'Other';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await _firestore.updateProduct(widget.product.id, {
        'name': _nameCtrl.text.trim(),
        'price': double.parse(_priceCtrl.text.trim()),
        'category': _category,
        'description': _descCtrl.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('পণ্যটি হালনাগাদ করা হয়েছে।')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('হালনাগাদ ব্যর্থ হয়েছে: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _imagePreview() {
    if (!widget.product.hasImage) {
      return Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.brown.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.brown.shade200),
        ),
        child: const Center(
          child: Icon(Icons.diamond_outlined, size: 44, color: Colors.brown),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.memory(
        base64Decode(widget.product.imageBase64),
        height: 160,
        width: double.infinity,
        fit: BoxFit.cover,
        cacheWidth: 800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.product.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _imagePreview(),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.qr_code_2, color: Colors.brown),
                    const SizedBox(width: 8),
                    Text('পণ্য কোড: ${widget.product.code}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'পণ্যের নাম',
                  border: OutlineInputBorder(),
                ),
                controller: _nameCtrl,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'পণ্যের নাম লিখুন' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'মূল্য',
                  prefixText: '৳ ',
                  border: OutlineInputBorder(),
                ),
                controller: _priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'মূল্য লিখুন';
                  if (double.tryParse(v.trim()) == null)
                    return 'সঠিক সংখ্যা লিখুন';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'ক্যাটাগরি',
                  border: OutlineInputBorder(),
                ),
                items: ProductCategories.values
                    .map((c) => DropdownMenuItem(
                        value: c, child: Text(ProductCategories.labelFor(c))))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 14),
              // Description is always visible and editable on this screen,
              // never hidden behind a toggle or separate view mode.
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'বর্ণনা',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                controller: _descCtrl,
                maxLines: 6,
                minLines: 3,
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.brown.shade800),
                  child: _saving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('সংরক্ষণ করুন',
                          style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
