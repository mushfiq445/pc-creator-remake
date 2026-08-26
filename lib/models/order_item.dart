import 'product.dart';

class OrderItem {
  final Product product;
  int quantity;

  OrderItem({required this.product, this.quantity = 1});

  double get subtotal => product.price * quantity;
}

class OrderData {
  final String receiptNo;
  final DateTime date;
  final String customerName;
  final String customerAddress;
  final String customerPhone;
  final List<OrderItem> items;

  /// Manually typed-in fees, entered by hand at checkout for every order.
  final double extraFee;
  final double deliveryFee;

  OrderData({
    required this.receiptNo,
    required this.date,
    required this.customerName,
    required this.customerAddress,
    required this.customerPhone,
    required this.items,
    this.extraFee = 0,
    this.deliveryFee = 0,
  });

  /// Sum of item subtotals only (before fees).
  double get itemsSubtotal => items.fold(0, (sum, item) => sum + item.subtotal);

  /// Final bill: items + extra fee + delivery fee.
  double get total => itemsSubtotal + extraFee + deliveryFee;
}
