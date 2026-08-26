import 'package:cloud_firestore/cloud_firestore.dart';

/// Strips everything except digits from a phone number so "01712-345678",
/// "01712 345678" and "01712345678" are all treated as the same customer
/// when matching against an existing ledger - phone numbers get typed
/// inconsistently at checkout, and grouping should be forgiving about
/// that instead of silently creating a duplicate profile.
String normalizePhoneForMatch(String phone) =>
    phone.replaceAll(RegExp(r'[^0-9]'), '');

/// Whether a single ledger entry added debt or reduced it. Mirrors the
/// enum + string-mapping pattern used by OrderStatus in order_record.dart
/// so a raw Firestore string never leaks past the model layer.
enum LedgerTransactionType { dueAdded, paymentReceived }

LedgerTransactionType _typeFromString(String? s) => s == 'payment_received'
    ? LedgerTransactionType.paymentReceived
    : LedgerTransactionType.dueAdded;

String _typeToString(LedgerTransactionType t) =>
    t == LedgerTransactionType.paymentReceived
        ? 'payment_received'
        : 'due_added';

/// One entry in a customer's ledger history: either debt that was added
/// ("বাকি যোগ হয়েছে") or a payment that was collected against it
/// ("পরিশোধ গ্রহণ করা হয়েছে"). Stored as a plain map inside the parent
/// CustomerLedger document's `transactions` array rather than as its own
/// subcollection - a single customer's full due history is small enough
/// (tens, not thousands, of entries) that reading it all at once with the
/// ledger is simpler and avoids an extra round trip.
class LedgerTransaction {
  final String id;
  final double amount;
  final LedgerTransactionType type;
  final DateTime date;
  final String note;

  LedgerTransaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.date,
    this.note = '',
  });

  bool get isDueAdded => type == LedgerTransactionType.dueAdded;
  bool get isPayment => type == LedgerTransactionType.paymentReceived;

  factory LedgerTransaction.fromMap(Map<String, dynamic> map) {
    return LedgerTransaction(
      id: map['id'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      type: _typeFromString(map['type'] as String?),
      date: (map['date'] is Timestamp)
          ? (map['date'] as Timestamp).toDate()
          : DateTime.now(),
      note: map['note'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'type': _typeToString(type),
      'date': Timestamp.fromDate(date),
      'note': note,
    };
  }
}

/// A single customer's running due/payment account ("বাকি খাতা").
///
/// [totalDue] is the *cumulative, all-time* debt ever added to this
/// ledger - it only ever goes up (via addDueToLedger). It is stored
/// directly on the document (rather than derived by summing
/// `due_added` transactions on every read) so the profile list and its
/// KPI totals can be computed without unpacking every transaction.
/// [totalPaid] is the mirror image, derived from the transaction list
/// itself since payments don't need their own denormalized counter.
class CustomerLedger {
  final String id;
  final String customerName;
  final String phone;

  /// A flexible fallback identifier for customers without a reliable
  /// phone number - e.g. a Facebook name/ID or a nickname staff use to
  /// recognize them. Used as the matching key (see FirestoreService.
  /// findExistingLedger) when [phone] is blank, so repeat check-ins for
  /// the same person still land on one combined profile instead of a
  /// new one each time.
  final String identifierCode;

  final double totalDue;
  final List<LedgerTransaction> transactions;
  final DateTime createdAt;
  final DateTime? updatedAt;

  CustomerLedger({
    required this.id,
    required this.customerName,
    required this.phone,
    this.identifierCode = '',
    required this.totalDue,
    required this.transactions,
    required this.createdAt,
    this.updatedAt,
  });

  /// Sum of every payment ever recorded against this ledger.
  double get totalPaid => transactions
      .where((t) => t.isPayment)
      .fold(0.0, (sum, t) => sum + t.amount);

  /// What the customer still owes right now. Can go negative if they've
  /// overpaid (shown to staff as a credit rather than clamped away).
  double get balanceRemaining => totalDue - totalPaid;

  bool get isSettled => balanceRemaining <= 0;

  /// Chronological (oldest-first) copy of [transactions] - handy for
  /// building a running-balance breakdown, e.g. in the PDF statement.
  List<LedgerTransaction> get transactionsOldestFirst =>
      [...transactions]..sort((a, b) => a.date.compareTo(b.date));

  factory CustomerLedger.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final txnsRaw = (data['transactions'] as List<dynamic>? ?? []);
    return CustomerLedger(
      id: doc.id,
      customerName: data['customerName'] ?? '',
      phone: data['phone'] ?? '',
      identifierCode: data['identifierCode'] ?? '',
      totalDue: (data['totalDue'] ?? 0).toDouble(),
      transactions: txnsRaw
          .map((e) => LedgerTransaction.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: (data['updatedAt'] is Timestamp)
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerName': customerName,
      'phone': phone,
      'phoneNormalized': normalizePhoneForMatch(phone),
      'identifierCode': identifierCode,
      'identifierCodeLower': identifierCode.trim().toLowerCase(),
      'totalDue': totalDue,
      'transactions': transactions.map((t) => t.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
