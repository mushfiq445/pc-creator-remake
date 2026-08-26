import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';
import '../services/gemini_service.dart';
import '../utils/code_generator.dart';
import '../utils/image_utils.dart';
import '../utils/permission_utils.dart';
import '../utils/product_categories.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '1');
  final _firestore = FirestoreService();
  final _gemini = GeminiService();
  final _picker = ImagePicker();

  final _categories = ProductCategories.values;
  String _category = ProductCategories.values.first;

  File? _imageFile;
  late final String _productCode;
  bool _saving = false;
  bool _compressing = false;
  bool _generatingDesc = false;

  @override
  void initState() {
    super.initState();
    _productCode = generateProductCode();
  }

  Future<void> _pickImage(ImageSource source) async {
    final granted = source == ImageSource.camera
        ? await PermissionUtils.requestCamera()
        : await PermissionUtils.requestGallery();

    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('অনুমতি প্রয়োজন। সেটিংস থেকে অনুমতি চালু করুন।'),
          action: SnackBarAction(
              label: 'সেটিংস', onPressed: PermissionUtils.openSettings),
        ),
      );
      return;
    }

    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('ছবি তুলুন'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('গ্যালারি থেকে বেছে নিন'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (_imageFile != null)
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('ছবি সরান'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _imageFile = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateDescription() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('বর্ণনা তৈরি করার আগে পণ্যের নাম লিখুন।')),
      );
      return;
    }
    setState(() => _generatingDesc = true);
    try {
      final desc = await _gemini.generateDescription(
        productName: _nameCtrl.text.trim(),
        category: _category,
      );
      setState(() => _descCtrl.text = desc);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('বর্ণনা তৈরি ব্যর্থ হয়েছে: $e')));
      }
    } finally {
      if (mounted) setState(() => _generatingDesc = false);
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      String imageBase64 = '';

      if (_imageFile != null) {
        setState(() => _compressing = true);
        final result = await ImageUtils.compressToBase64(_imageFile!);
        setState(() => _compressing = false);

        if (result == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text(
                    'ছবিটি সংকুচিত করা যায়নি, ছোট আকারের একটি ছবি ব্যবহার করুন।')));
          }
          setState(() => _saving = false);
          return;
        }
        imageBase64 = result;
      }

      final product = Product(
        id: '',
        code: _productCode,
        name: _nameCtrl.text.trim(),
        category: _category,
        description: _descCtrl.text.trim(),
        price: double.parse(_priceCtrl.text.trim()),
        imageBase64: imageBase64,
        stockQuantity: int.tryParse(_stockCtrl.text.trim()) ?? 0,
        createdAt: DateTime.now().toIso8601String(),
      );

      // ফায়ারবেসে পুশ করা হলো, await তুলে দেওয়া হয়েছে অফলাইন সাপোর্টের জন্য
      _firestore.addProduct(product).catchError((e) {
        print("Offline Sync Queue Error: $e");
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('পণ্য সেভ হয়েছে! (অফলাইনে থাকলে ইন্টারনেট আসার পর সার্ভারে আপলোড হবে)'),
            duration: Duration(seconds: 4),
          )
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('পণ্য সংরক্ষণ ব্যর্থ হয়েছে: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('পণ্য যোগ করুন')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _showImageSourceSheet,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.brown.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.brown.shade200),
                  ),
                  child: _imageFile == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.diamond_outlined,
                                size: 44, color: Colors.brown),
                            SizedBox(height: 8),
                            Text('ছবি যোগ করুন (ঐচ্ছিক)',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            SizedBox(height: 2),
                            Text('ছবি ছাড়াই সংরক্ষণ করা যাবে',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.brown)),
                          ],
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(_imageFile!,
                                  fit: BoxFit.cover, cacheWidth: 800),
                            ),
                            if (_compressing)
                              Container(
                                color: Colors.black45,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                      color: Colors.white),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),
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
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                    labelText: 'ক্যাটাগরি', border: OutlineInputBorder()),
                items: _categories
                    .map((c) => DropdownMenuItem(
                        value: c, child: Text(ProductCategories.labelFor(c))))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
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
                  if (double.tryParse(v.trim()) == null) {
                    return 'সঠিক সংখ্যা লিখুন';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'স্টক পরিমাণ',
                  border: OutlineInputBorder(),
                ),
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'স্টক পরিমাণ লিখুন';
                  if (int.tryParse(v.trim()) == null) {
                    return 'সঠিক সংখ্যা লিখুন';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                decoration: InputDecoration(
                  labelText: 'বর্ণনা (ঐচ্ছিক)',
                  border: const OutlineInputBorder(),
                  suffixIcon: _generatingDesc
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : IconButton(
                          icon: const Icon(Icons.auto_awesome,
                              color: Colors.brown),
                          tooltip: 'AI দিয়ে বর্ণনা তৈরি করুন',
                          onPressed: _generateDescription,
                        ),
                ),
                controller: _descCtrl,
                maxLines: 4,
              ),
              const SizedBox(height: 14),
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
                    Text('পণ্য কোড: $_productCode',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _saveProduct,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.brown.shade800),
                  child: _saving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('পণ্য সংরক্ষণ করুন',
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
