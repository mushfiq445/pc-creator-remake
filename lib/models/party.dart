class Party {
  final String id;
  final String name;
  final String phone;
  final String type;
  final double balance;
  final String address;
  final String createdAt;

  Party({
    required this.id,
    required this.name,
    required this.phone,
    required this.type,
    required this.balance,
    required this.address,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'type': type,
      'balance': balance,
      'address': address,
      'created_at': createdAt,
    };
  }

  factory Party.fromMap(Map<String, dynamic> map) {
    return Party(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      type: map['type'],
      balance: map['balance'],
      address: map['address'],
      createdAt: map['created_at'],
    );
  }
}
