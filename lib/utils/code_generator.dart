import 'dart:math';

/// Generates a unique, human-readable product code like: NZH-93417-482
/// Combines a timestamp fragment (so codes sort roughly by creation time)
/// with a random 3-digit suffix to avoid collisions between two devices
/// adding products at the same time before Firestore confirms the write.
String generateProductCode() {
  final now = DateTime.now();
  final timePart =
      now.millisecondsSinceEpoch.toString().substring(6); // last digits
  final rand = Random();
  final randPart = (100 + rand.nextInt(900)).toString(); // 100-999
  return 'NZH-$timePart-$randPart';
}

/// Generates a receipt number like: RCPT-20260706-1830-27
String generateReceiptNumber() {
  final now = DateTime.now();
  final datePart =
      '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
  final timePart =
      '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
  final rand = Random().nextInt(90) + 10;
  return 'RCPT-$datePart-$timePart-$rand';
}

/// Generates a unique id for a single ledger transaction (a due-added or
/// payment-received entry inside a CustomerLedger). Only needs to be
/// unique within one ledger document's transactions array, so a
/// millisecond timestamp plus a random suffix is more than enough - no
/// need to pull in the `uuid` package for this.
String generateLedgerTxnId() {
  final now = DateTime.now();
  final timePart = now.microsecondsSinceEpoch.toString();
  final rand = Random().nextInt(9000) + 1000;
  return 'txn-$timePart-$rand';
}
