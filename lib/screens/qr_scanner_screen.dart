import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';
import '../utils/permission_utils.dart';

/// Scans a barcode/QR code printed on a product tag and returns the
/// matching [Product] via Navigator.pop, so the caller (checkout screen)
/// can add it straight to the cart. The scanned value is matched against
/// Product.code (see utils/code_generator.dart) - print that code as a QR
/// sticker (ProductCard has a "Show QR" button for this) and stick it on
/// each physical piece.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _controller = MobileScannerController();
  final _firestore = FirestoreService();
  bool _processing = false;
  String? _error;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      final product = await _firestore.getProductByCode(code);
      if (!mounted) return;
      if (product == null) {
        setState(() {
          _error = 'কোনো পণ্য পাওয়া যায়নি: $code';
          _processing = false;
        });
        return;
      }
      Navigator.pop(context, product);
    } catch (e) {
      setState(() {
        _error = 'ত্রুটি: $e';
        _processing = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('পণ্য স্ক্যান করুন'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: FutureBuilder<bool>(
        future: PermissionUtils.requestCamera(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data != true) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('স্ক্যান করার জন্য ক্যামেরা অনুমতি প্রয়োজন।'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: PermissionUtils.openSettings,
                      child: const Text('সেটিংস খুলুন'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Stack(
            children: [
              MobileScanner(controller: _controller, onDetect: _onDetect),
              // Simple viewfinder frame overlay.
              Center(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              if (_processing)
                Container(
                  color: Colors.black45,
                  child: const Center(
                      child: CircularProgressIndicator(color: Colors.white)),
                ),
              if (_error != null)
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(color: Colors.white)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
