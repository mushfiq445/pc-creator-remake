class AppTransaction {
  final String id;
  final String partyId;
  final String type;
  final double amount;
  final String note;
  final String date;
  final String createdAt;

  AppTransaction({
    required this.id,
    required this.partyId,
    required this.type,
    required this.amount,
    required this.note,
    required this.date,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'party_id': partyId,
      'type': type,
      'amount': amount,
      'note': note,
      'date': date,
      'created_at': createdAt,
    };
  }

  factory AppTransaction.fromMap(Map<String, dynamic> map) {
    return AppTransaction(
      id: map['id'],
      partyId: map['party_id'],
      type: map['type'],
      amount: map['amount'],
      note: map['note'],
      date: map['date'],
      createdAt: map['created_at'],
    );
  }
}
