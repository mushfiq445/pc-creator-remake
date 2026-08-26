class Staff {
  final String id;
  final String name;
  final String role;
  final String phone;

  Staff({
    required this.id,
    required this.name,
    required this.role,
    required this.phone,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'phone': phone,
    };
  }

  factory Staff.fromMap(Map<String, dynamic> map) {
    return Staff(
      id: map['id'],
      name: map['name'],
      role: map['role'],
      phone: map['phone'],
    );
  }
}
