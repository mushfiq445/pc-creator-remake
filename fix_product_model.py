import sys

with open('/app/lib/models/product.dart', 'r') as f:
    content = f.read()

# I need to restore fromDoc and also add missing properties like category, hasImage, isLowStock, createdAt type
new_content = """import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String code;
  final String name;
  final String description;
  final double price;
  final int stockQuantity;
  final String imageBase64;
  final String createdAt;
  final String category;

  Product({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.price,
    required this.stockQuantity,
    required this.imageBase64,
    required this.createdAt,
    this.category = 'None',
  });

  bool get hasImage => imageBase64.isNotEmpty;
  bool get isLowStock => stockQuantity > 0 && stockQuantity <= 3; // Example logic

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'description': description,
      'price': price,
      'stock_quantity': stockQuantity,
      'image_base64': imageBase64,
      'created_at': createdAt,
      'category': category,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] ?? '',
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: map['price']?.toDouble() ?? 0.0,
      stockQuantity: map['stock_quantity'] ?? 0,
      imageBase64: map['image_base64'] ?? '',
      createdAt: map['created_at'] ?? '',
      category: map['category'] ?? 'None',
    );
  }

  factory Product.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      code: data['code'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      stockQuantity: data['stockQuantity'] ?? 0,
      imageBase64: data['imageBase64'] ?? '',
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate().toIso8601String() : DateTime.now().toIso8601String(),
      category: data['category'] ?? 'None',
    );
  }
}
"""
with open('/app/lib/models/product.dart', 'w') as f:
    f.write(new_content)
