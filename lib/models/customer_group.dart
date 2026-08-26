import 'order_record.dart';

/// One unique (name, address) combination that has ordered under a shared
/// phone number - e.g. someone who ordered as "Mushfiq" and also, on a
/// different order, gave the address as their office instead of home.
/// Each profile keeps its own order history.
class CustomerProfile {
  final String name;
  final String address;
  final String phone;
  final List<OrderRecord> orders; // sorted newest first

  CustomerProfile({
    required this.name,
    required this.address,
    required this.phone,
    required this.orders,
  });

  DateTime get lastOrderAt => orders.first.date;

  double get totalSpent =>
      orders.where((o) => !o.isCancelled).fold(0.0, (sum, o) => sum + o.total);

  int get activeOrderCount => orders.where((o) => !o.isCancelled).length;
}

/// All profiles that share one phone number. This is the unit shown on the
/// main customer list: one card per phone number, using the most recently
/// used name as the display name, even though several differently-named
/// profiles (and Firestore customer documents) may sit underneath it.
class CustomerGroup {
  final String phone;
  final List<CustomerProfile> profiles; // sorted by lastOrderAt, newest first

  CustomerGroup({required this.phone, required this.profiles});

  String get latestName =>
      profiles.first.name.isEmpty ? 'অজানা গ্রাহক' : profiles.first.name;

  DateTime get lastOrderAt => profiles.first.lastOrderAt;

  double get totalSpent => profiles.fold(0.0, (sum, p) => sum + p.totalSpent);

  int get activeOrderCount =>
      profiles.fold(0, (sum, p) => sum + p.activeOrderCount);

  int get totalOrderCount =>
      profiles.fold(0, (sum, p) => sum + p.orders.length);
}

/// Groups a flat list of orders into phone-number groups, each containing
/// the distinct name/address profiles seen under that number. Orders with
/// a blank phone are grouped under an "unknown" bucket per order id so
/// they still show up instead of silently disappearing.
List<CustomerGroup> groupOrdersByPhone(List<OrderRecord> orders) {
  final Map<String, Map<String, List<OrderRecord>>> byPhoneThenProfile = {};

  for (final order in orders) {
    final phone = order.customerPhone.trim().isEmpty
        ? 'unknown-${order.id}'
        : order.customerPhone.trim();
    final profileKey =
        '${order.customerName.trim()}|${order.customerAddress.trim()}';

    byPhoneThenProfile.putIfAbsent(phone, () => {});
    byPhoneThenProfile[phone]!.putIfAbsent(profileKey, () => []).add(order);
  }

  final groups = <CustomerGroup>[];
  byPhoneThenProfile.forEach((phone, profileMap) {
    final profiles = profileMap.entries.map((entry) {
      final sortedOrders = [...entry.value]
        ..sort((a, b) => b.date.compareTo(a.date));
      final first = sortedOrders.first;
      return CustomerProfile(
        name: first.customerName,
        address: first.customerAddress,
        phone: phone,
        orders: sortedOrders,
      );
    }).toList()
      ..sort((a, b) => b.lastOrderAt.compareTo(a.lastOrderAt));

    groups.add(CustomerGroup(
      phone: phone.startsWith('unknown-') ? 'অজানা নম্বর' : phone,
      profiles: profiles,
    ));
  });

  groups.sort((a, b) => b.lastOrderAt.compareTo(a.lastOrderAt));
  return groups;
}
