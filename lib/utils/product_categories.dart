/// Shared product category list, used by both the Add Product and Edit
/// Product (sub-profile) screens.
///
/// The English string on the left is what's stored in Firestore (so
/// existing data and any reporting/filtering logic keeps working
/// unchanged). The Bangla string on the right is only ever shown in the
/// UI - it's never written to the database.
class ProductCategories {
  ProductCategories._();

  /// Firestore value -> Bangla label shown in dropdowns.
  static const Map<String, String> labels = {
    'Ring': 'আংটি',
    'Necklace': 'গলার হার',
    'Earring': 'কানের দুল',
    'Bracelet': 'চুড়ি / ব্রেসলেট',
    'Anklet': 'নূপুর',
    'Other': 'অন্যান্য',
  };

  /// Firestore values, in display order.
  static List<String> get values => labels.keys.toList();

  /// Bangla label for a given Firestore category value. Falls back to the
  /// raw value itself for any legacy/unmapped category already sitting in
  /// Firestore, so old data never renders as a blank string.
  static String labelFor(String category) => labels[category] ?? category;
}
