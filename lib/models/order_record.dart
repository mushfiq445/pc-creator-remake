import 'package:cloud_firestore/cloud_firestore.dart';

class OrderLineItem {
  final String productId;
  final String code;
  final String name;
  final double price;
  final int quantity;
  final double subtotal;

  OrderLineItem({
    required this.productId,
    required this.code,
    required this.name,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderLineItem.fromMap(Map<String, dynamic> map) {
    return OrderLineItem(
      productId: map['productId'] ?? '',
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      quantity: (map['quantity'] ?? 0) is int
          ? (map['quantity'] ?? 0)
          : (map['quantity'] as num).toInt(),
      subtotal: (map['subtotal'] ?? 0).toDouble(),
    );
  }
}

/// Read-model for a saved order document. Used by the Dashboard (sales
/// analytics) and Customer Loyalty Profile screens - the write path in
/// FirestoreService.saveOrder() stores the same shape.
/// Order lifecycle status. Cancelled orders are never deleted - they stay
/// in Firestore for the customer's history, just flagged so they no
/// longer count toward sales totals or loyalty spend.
enum OrderStatus { active, cancelled }

OrderStatus _statusFromString(String? s) =>
    s == 'cancelled' ? OrderStatus.cancelled : OrderStatus.active;

class OrderRecord {
  final String id;
  final String receiptNo;
  final DateTime date;
  final String customerId;
  final String customerName;
  final String customerAddress;
  final String customerPhone;
  final double itemsSubtotal;
  final double extraFee;
  final double deliveryFee;
  final double total;
  final List<OrderLineItem> items;
  final OrderStatus status;
  final DateTime? updatedAt;

  OrderRecord({
    required this.id,
    required this.receiptNo,
    required this.date,
    required this.customerId,
    required this.customerName,
    this.customerAddress = '',
    this.customerPhone = '',
    required this.itemsSubtotal,
    required this.extraFee,
    required this.deliveryFee,
    required this.total,
    required this.items,
    this.status = OrderStatus.active,
    this.updatedAt,
  });

  bool get isCancelled => status == OrderStatus.cancelled;

  factory OrderRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final itemsRaw = (data['items'] as List<dynamic>? ?? []);
    return OrderRecord(
      id: doc.id,
      receiptNo: data['receiptNo'] ?? '',
      date: (data['date'] is Timestamp)
          ? (data['date'] as Timestamp).toDate()
          : DateTime.now(),
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerAddress: data['customerAddress'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      itemsSubtotal: (data['itemsSubtotal'] ?? 0).toDouble(),
      extraFee: (data['extraFee'] ?? 0).toDouble(),
      deliveryFee: (data['deliveryFee'] ?? 0).toDouble(),
      total: (data['total'] ?? 0).toDouble(),
      items: itemsRaw
          .map((e) => OrderLineItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      status: _statusFromString(data['status'] as String?),
      updatedAt: (data['updatedAt'] is Timestamp)
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
