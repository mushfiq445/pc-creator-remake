import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../models/order_item.dart';
import '../models/order_record.dart';
import '../models/customer_ledger.dart';
import '../utils/code_generator.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');
  CollectionReference<Map<String, dynamic>> get _ledgers =>
      _db.collection('ledgers');

  // ---------------- PRODUCTS ----------------

  /// Real-time stream of all products, newest first.
  /// Two devices watching this stream will see every add/edit instantly.
  Stream<List<Product>> streamProducts() {
    return _products
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Product.fromDoc(d)).toList());
  }

  Future<void> addProduct(Product product) {
    return _products.doc().set(product.toMap());
  }

  Future<void> deleteProduct(String productId) {
    return _products.doc(productId).delete();
  }

  /// Client-side filter by name (case-insensitive contains) or exact/partial
  /// code match. Firestore has no native full-text search, and product
  /// catalogs for a small jewelry business are typically small enough
  /// (hundreds, not millions) that filtering the live stream client-side
  /// is simple and fast. For very large catalogs, consider Algolia.
  List<Product> filterProducts(List<Product> all, String query) {
    if (query.trim().isEmpty) return all;
    final q = query.trim().toLowerCase();
    return all
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.code.toLowerCase().contains(q))
        .toList();
  }

  /// Low-stock products (stockQuantity <= lowStockThreshold). Firestore
  /// can't compare two fields against each other in a query, so we stream
  /// all products and filter client-side - fine for a small jewelry
  /// catalog (hundreds, not millions, of items).
  Stream<List<Product>> streamLowStockProducts() {
    return streamProducts()
        .map((all) => all.where((p) => p.isLowStock).toList());
  }

  /// Looks up a single product by its printed code - used by the QR/barcode
  /// scanner at checkout. Returns null if no product matches.
  Future<Product?> getProductByCode(String code) async {
    final snap =
        await _products.where('code', isEqualTo: code.trim()).limit(1).get();
    if (snap.docs.isEmpty) return null;
    return Product.fromDoc(snap.docs.first);
  }

  // ---------------- ORDERS ----------------

  /// [customerId] is kept for forward-compatibility (e.g. if a real
  /// customer-accounts feature is added later) but is not required for
  /// anything today - the order document itself carries the customer's
  /// name/address/phone, and that's all the Customers screen needs to
  /// group orders by phone. Pass an empty string if you don't have one.
  Future<void> saveOrder(OrderData order, String customerId) async {
    final orderRef = _orders.doc();
    final batch = _db.batch();

    batch.set(orderRef, {
      'receiptNo': order.receiptNo,
      'date': Timestamp.fromDate(order.date),
      'customerId': customerId,
      'customerName': order.customerName,
      'customerAddress': order.customerAddress,
      'customerPhone': order.customerPhone,
      'itemsSubtotal': order.itemsSubtotal,
      'extraFee': order.extraFee,
      'deliveryFee': order.deliveryFee,
      'total': order.total,
      'items': order.items
          .map((i) => {
                'productId': i.product.id,
                'code': i.product.code,
                'name': i.product.name,
                'price': i.product.price,
                'quantity': i.quantity,
                'subtotal': i.subtotal,
              })
          .toList(),
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
    });

    for (final item in order.items) {
      if (item.product.id.isEmpty) continue;
      batch.update(_products.doc(item.product.id), {
        'stockQuantity': FieldValue.increment(-item.quantity),
      });
    }

    await batch.commit();

    // Integrate with ledger
    if (order.customerPhone.isNotEmpty) {
      String ledgerId = '';
      final existingLedger =
          await findExistingLedger(phone: order.customerPhone);
      if (existingLedger != null) {
        ledgerId = existingLedger.id;
      } else {
        ledgerId = await createLedgerProfile(
          customerName: order.customerName,
          phone: order.customerPhone,
          initialDue: 0,
        );
      }

      await addDueToLedger(
        ledgerId: ledgerId,
        amount: order.total,
        note: 'Order ${order.receiptNo}',
      );
    }
  }

  Future<void> updateProduct(String productId, Map<String, dynamic> fields) {
    return _products.doc(productId).update(fields);
  }

  /// All orders, most recent first - used by the Dashboard to compute
  /// daily/weekly sales totals and top-selling products. [limit] keeps
  /// this bounded for larger histories; the Dashboard defaults to a
  /// generous limit since a small jewelry business won't have millions
  /// of orders.
  Stream<List<OrderRecord>> streamAllOrders({int limit = 500}) {
    return _orders
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => OrderRecord.fromDoc(d)).toList());
  }

  /// Cancels an order without deleting it: flips its status to
  /// 'cancelled' and restocks every item it contained (inventory count
  /// goes back up by exactly the quantity that was sold). Cancelling an
  /// already-cancelled order is a no-op so stock is never restocked twice.
  Future<void> cancelOrder(String orderId) async {
    final orderRef = _orders.doc(orderId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (!snap.exists) throw Exception('অর্ডারটি খুঁজে পাওয়া যায়নি।');
      final data = snap.data()!;
      if (data['status'] == 'cancelled') return; // already cancelled

      final itemsRaw = (data['items'] as List<dynamic>? ?? []);
      for (final raw in itemsRaw) {
        final item = Map<String, dynamic>.from(raw);
        final productId = item['productId'] as String? ?? '';
        final qty = (item['quantity'] as num?)?.toInt() ?? 0;
        if (productId.isNotEmpty && qty > 0) {
          tx.update(_products.doc(productId), {
            'stockQuantity': FieldValue.increment(qty),
          });
        }
      }

      tx.update(orderRef, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Edits an active order's line items and/or fees. Restocking is
  /// computed as the DELTA between old and new quantity per product, so:
  ///  - removing an item, or lowering its quantity, adds stock back
  ///  - raising a quantity (or adding a new item) takes more stock out
  /// A cancelled order can't be edited - cancel/restock is final; create
  /// a fresh order instead.
  Future<void> updateOrder({
    required String orderId,
    required List<OrderItem> newItems,
    required double extraFee,
    required double deliveryFee,
  }) async {
    final orderRef = _orders.doc(orderId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (!snap.exists) throw Exception('অর্ডারটি খুঁজে পাওয়া যায়নি।');
      final data = snap.data()!;
      if (data['status'] == 'cancelled') {
        throw Exception('বাতিল করা অর্ডার সম্পাদনা করা যাবে না।');
      }

      final oldItemsRaw = (data['items'] as List<dynamic>? ?? []);
      final Map<String, int> oldQtyByProduct = {};
      for (final raw in oldItemsRaw) {
        final m = Map<String, dynamic>.from(raw);
        final pid = m['productId'] as String? ?? '';
        if (pid.isEmpty) continue;
        oldQtyByProduct[pid] = (oldQtyByProduct[pid] ?? 0) +
            ((m['quantity'] as num?)?.toInt() ?? 0);
      }

      final Map<String, int> newQtyByProduct = {};
      for (final i in newItems) {
        if (i.product.id.isEmpty) continue;
        newQtyByProduct[i.product.id] =
            (newQtyByProduct[i.product.id] ?? 0) + i.quantity;
      }

      final allProductIds = {...oldQtyByProduct.keys, ...newQtyByProduct.keys};
      for (final pid in allProductIds) {
        final oldQty = oldQtyByProduct[pid] ?? 0;
        final newQty = newQtyByProduct[pid] ?? 0;
        final delta = oldQty - newQty; // >0 restock, <0 extra deduction
        if (delta != 0) {
          tx.update(_products.doc(pid),
              {'stockQuantity': FieldValue.increment(delta)});
        }
      }

      final itemsSubtotal = newItems.fold(0.0, (sum, i) => sum + i.subtotal);
      tx.update(orderRef, {
        'items': newItems
            .map((i) => {
                  'productId': i.product.id,
                  'code': i.product.code,
                  'name': i.product.name,
                  'price': i.product.price,
                  'quantity': i.quantity,
                  'subtotal': i.subtotal,
                })
            .toList(),
        'itemsSubtotal': itemsSubtotal,
        'extraFee': extraFee,
        'deliveryFee': deliveryFee,
        'total': itemsSubtotal + extraFee + deliveryFee,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ---------------- PAYMENT HISTORY / বাকি খাতা (CUSTOMER LEDGERS) ----------------

  /// Real-time stream of every customer ledger, most recently active
  /// first (a new due or payment on a profile bumps it back to the top,
  /// same feel as a chat/inbox list).
  Stream<List<CustomerLedger>> streamCustomerLedgers() {
    return _ledgers.orderBy('updatedAt', descending: true).snapshots().map(
        (snap) => snap.docs.map((d) => CustomerLedger.fromDoc(d)).toList());
  }

  /// Looks for an existing ledger profile that matches [phone] (after
  /// stripping formatting) or, failing that, [identifierCode]
  /// (case-insensitive) - phone checked first since it's the more
  /// reliable identifier. Returns null if neither matches anything, in
  /// which case the caller should create a fresh profile.
  ///
  /// This is what makes repeat check-ins for the same customer land on
  /// one combined "বাকি খাতা" profile instead of a new, disconnected one
  /// every time - see createLedgerProfile's caller in
  /// PaymentHistoryScreen for how the two are used together.
  Future<CustomerLedger?> findExistingLedger(
      {String phone = '', String identifierCode = ''}) async {
    final normalizedPhone = normalizePhoneForMatch(phone);
    if (normalizedPhone.isNotEmpty) {
      final snap = await _ledgers
          .where('phoneNormalized', isEqualTo: normalizedPhone)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) return CustomerLedger.fromDoc(snap.docs.first);
    }

    final normalizedId = identifierCode.trim().toLowerCase();
    if (normalizedId.isNotEmpty) {
      final snap = await _ledgers
          .where('identifierCodeLower', isEqualTo: normalizedId)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) return CustomerLedger.fromDoc(snap.docs.first);
    }

    return null;
  }

  /// Creates a brand-new ledger profile for a customer. [initialDue] and
  /// [initialPaid] are optional starting balances (e.g. onboarding a
  /// customer who already owed money before this feature existed) - each
  /// becomes its own transaction so the history stays accurate, rather
  /// than a mystery opening balance with no entry behind it.
  ///
  /// Callers should check findExistingLedger() first and merge into that
  /// profile instead of calling this again for a customer who already
  /// has one - this method itself does not check for duplicates, so it
  /// will happily create a second profile for the same phone number if
  /// asked to.
  Future<String> createLedgerProfile({
    required String customerName,
    required String phone,
    String identifierCode = '',
    required double initialDue,
    double initialPaid = 0.0,
  }) async {
    final docRef = _ledgers.doc();
    final now = Timestamp.now();
    final transactions = <Map<String, dynamic>>[];

    if (initialDue > 0) {
      transactions.add({
        'id': generateLedgerTxnId(),
        'amount': initialDue,
        'type': 'due_added',
        'date': now,
        'note': 'প্রাথমিক বাকি',
      });
    }
    if (initialPaid > 0) {
      transactions.add({
        'id': generateLedgerTxnId(),
        'amount': initialPaid,
        'type': 'payment_received',
        'date': now,
        'note': 'প্রাথমিক পরিশোধ',
      });
    }

    await docRef.set({
      'customerName': customerName.trim(),
      'phone': phone.trim(),
      'phoneNormalized': normalizePhoneForMatch(phone),
      'identifierCode': identifierCode.trim(),
      'identifierCodeLower': identifierCode.trim().toLowerCase(),
      'totalDue': initialDue,
      'transactions': transactions,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Adds new debt to a ledger (e.g. customer took jewelry on credit).
  /// Increments the denormalized `totalDue` counter and appends a
  /// `due_added` transaction, inside a Firestore transaction so two
  /// staff members updating the same ledger at once can't clobber each
  /// other's amount.
  Future<void> addDueToLedger({
    required String ledgerId,
    required double amount,
    String note = '',
  }) async {
    if (amount <= 0) {
      throw Exception('পরিমাণ শূন্যের চেয়ে বেশি হতে হবে।');
    }
    final ref = _ledgers.doc(ledgerId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('হিসাবটি খুঁজে পাওয়া যায়নি।');
      final data = snap.data()!;

      final txns = (data['transactions'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      txns.add({
        'id': generateLedgerTxnId(),
        'amount': amount,
        'type': 'due_added',
        'date': Timestamp.now(),
        'note': note,
      });

      final currentTotalDue = (data['totalDue'] ?? 0).toDouble();
      tx.update(ref, {
        'transactions': txns,
        'totalDue': currentTotalDue + amount,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Records a payment collected from the customer (partial or full).
  /// `totalDue` is left untouched - it is always the all-time debt total,
  /// while CustomerLedger.balanceRemaining subtracts the sum of payments
  /// (including this new one) from it to get what's still owed.
  Future<void> recordPaymentToLedger({
    required String ledgerId,
    required double amount,
    String note = '',
  }) async {
    if (amount <= 0) {
      throw Exception('পরিমাণ শূন্যের চেয়ে বেশি হতে হবে।');
    }
    final ref = _ledgers.doc(ledgerId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('হিসাবটি খুঁজে পাওয়া যায়নি।');
      final data = snap.data()!;

      final txns = (data['transactions'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      txns.add({
        'id': generateLedgerTxnId(),
        'amount': amount,
        'type': 'payment_received',
        'date': Timestamp.now(),
        'note': note,
      });

      tx.update(ref, {
        'transactions': txns,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Permanently deletes a customer's ledger profile and its entire
  /// transaction history. There is no soft-delete/undo here (unlike
  /// order cancellation) since a ledger carries no inventory side
  /// effects to reverse - callers should confirm with the user first.
  Future<void> deleteLedgerProfile(String ledgerId) {
    return _ledgers.doc(ledgerId).delete();
  }
}
