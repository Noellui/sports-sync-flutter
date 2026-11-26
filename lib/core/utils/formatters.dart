import 'package:intl/intl.dart';

/// Display formatting helpers (prices, dates, times).
class Formatters {
  Formatters._();

  static final NumberFormat _inr = NumberFormat('#,##0.00', 'en_IN');
  static final DateFormat _day = DateFormat('EEE, d MMM');
  static final DateFormat _dayYear = DateFormat('d MMM yyyy');
  static final DateFormat _time = DateFormat('h:mm a');

  /// `₹1,200` (Indian grouping, no decimals when whole).
  static String currency(double amount) {
    final text = _inr.format(amount);
    final trimmed = text.endsWith('.00')
        ? text.substring(0, text.length - 3)
        : text;
    return '₹$trimmed';
  }

  /// `Mon, 14 Jul`
  static String date(DateTime d) => _day.format(d);

  /// `14 Jul 2026`
  static String dateYear(DateTime d) => _dayYear.format(d);

  /// `6:00 PM`
  static String time(DateTime d) => _time.format(d);

  /// `Mon, 14 Jul • 6:00 PM – 7:00 PM`
  static String slotRange(DateTime start, DateTime end) =>
      '${_day.format(start)}  •  ${_time.format(start)} – ${_time.format(end)}';

  /// `Mon, 14 Jul 2026, 6:00 PM`
  static String dateTime(DateTime d) => '${_dayYear.format(d)}, ${_time.format(d)}';

  /// Relative countdown: `Starts in 2 days` / `Tomorrow` / `Today`.
  static String countdown(DateTime target, {DateTime? now}) {
    final today = (now ?? DateTime.now());
    final startOfToday = DateTime(today.year, today.month, today.day);
    final startOfTarget = DateTime(target.year, target.month, target.day);
    final days = startOfTarget.difference(startOfToday).inDays;

    switch (days) {
      case < 0:
        return 'Started';
      case 0:
        return 'Starts today';
      case 1:
        return 'Starts tomorrow';
      default:
        return 'Starts in $days days';
    }
  }

  /// `+91 98765 43210` style, best-effort.
  static String phone(String raw) => raw;
}
