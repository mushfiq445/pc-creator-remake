import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/product.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToOrder;
  final VoidCallback onDelete;

  /// Called when the card itself (name/image/subtitle area) is tapped.
  /// Used to open the Product Detail/Edit sub-profile screen. Optional so
  /// existing call sites that don't need this keep compiling unchanged.
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onAddToOrder,
    required this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: product.hasImage
              ? Image.memory(
                  base64Decode(product.imageBase64),
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  // Decode at (roughly) the display size rather than the
                  // stored image's full resolution - on a low-RAM Android
                  // 7+ device, decoding every list thumbnail at full size
                  // is the single biggest cause of jank/lag in a scrolling
                  // list like this one. 112 = 56 logical px * 2x for
                  // sharper screens.
                  cacheWidth: 112,
                  cacheHeight: 112,
                  errorBuilder: (_, __, ___) => _placeholder(),
                )
              : _placeholder(),
        ),
        title: Text(product.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          'কোড: ${product.code}\n৳${product.price.toStringAsFixed(2)} · স্টক: ${product.stockQuantity}'
          '${product.isLowStock ? '  ⚠️ কম স্টক' : ''}',
          style:
              TextStyle(color: product.isLowStock ? Colors.red.shade700 : null),
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.qr_code_2, color: Colors.brown),
              onPressed: () => _showQrDialog(context),
              tooltip: 'QR কোড দেখুন (প্রিন্টের জন্য)',
            ),
            IconButton(
              icon: const Icon(Icons.add_shopping_cart, color: Colors.brown),
              onPressed: onAddToOrder,
              tooltip: 'অর্ডারে যোগ করুন',
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: onDelete,
              tooltip: 'পণ্য মুছুন',
            ),
          ],
        ),
      ),
    );
  }

  void _showQrDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(
                data: product.code, size: 200, backgroundColor: Colors.white),
            const SizedBox(height: 12),
            Text(product.code,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text(
              'এই QR কোডটি প্রিন্ট করে পণ্যের সাথে লাগান - চেকআউটে স্ক্যান করে দ্রুত পণ্য খুঁজে পাওয়া যাবে।',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('বন্ধ করুন')),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
        width: 56,
        height: 56,
        color: Colors.brown.shade100,
        child: const Icon(Icons.diamond_outlined, color: Colors.brown),
      );
}
