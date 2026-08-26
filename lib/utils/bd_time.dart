import 'package:intl/intl.dart';

/// Bangladesh Standard Time is a fixed UTC+6 offset (no daylight saving).
/// Firestore `Timestamp.toDate()` returns a `DateTime` in the *device's*
/// local timezone, which is usually correct for a Bangladesh-based shop but
/// is not guaranteed (a device with the wrong system timezone would then
/// show wrong order/receipt times). Converting explicitly through UTC keeps
/// every timestamp shown to the user - customer lists, order history,
/// receipts, dashboard - correct regardless of the device's own clock
/// settings.
class BdTime {
  static const Duration _offset = Duration(hours: 6);

  /// Converts any [DateTime] (local or UTC) to the equivalent wall-clock
  /// time in Bangladesh (UTC+6).
  static DateTime toBd(DateTime dt) => dt.toUtc().add(_offset);

  /// The current moment, expressed as Bangladesh wall-clock time.
  static DateTime now() => toBd(DateTime.now());

  /// Formats [dt] as Bangladesh time using [pattern] (default matches the
  /// receipt/order date style used across the app).
  static String format(DateTime dt, [String pattern = 'dd MMM yyyy, hh:mm a']) {
    return DateFormat(pattern).format(toBd(dt));
  }

  /// Midnight (00:00) in Bangladesh time for the day that [dt] falls on -
  /// used to bucket "today" / "last 7 days" correctly by Bangladesh date
  /// instead of the device's local date.
  static DateTime startOfBdDay(DateTime dt) {
    final bd = toBd(dt);
    return DateTime(bd.year, bd.month, bd.day);
  }

  static bool isSameBdDay(DateTime a, DateTime b) {
    final ba = toBd(a);
    final bb = toBd(b);
    return ba.year == bb.year && ba.month == bb.month && ba.day == bb.day;
  }
}
