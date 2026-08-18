import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final _currencyFormatter = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  static final _shortCurrencyFormatter = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 0,
  );

  static final _dateFormatter = DateFormat('MMM dd, yyyy');
  static final _shortDateFormatter = DateFormat('MMM dd');
  static final _monthYearFormatter = DateFormat('MMMM yyyy');
  static final _timeFormatter = DateFormat('hh:mm a');

  /// Formats a double as currency: $1,234.56
  static String currency(double amount) =>
      _currencyFormatter.format(amount);

  /// Formats a double as short currency (no decimals): $1,234
  static String shortCurrency(double amount) =>
      _shortCurrencyFormatter.format(amount);

  /// Formats a DateTime as: Jan 15, 2025
  static String date(DateTime date) => _dateFormatter.format(date);

  /// Formats a DateTime as: Jan 15
  static String shortDate(DateTime date) => _shortDateFormatter.format(date);

  /// Formats a DateTime as: January 2025
  static String monthYear(DateTime date) => _monthYearFormatter.format(date);

  /// Formats a DateTime as: 02:30 PM
  static String time(DateTime date) => _timeFormatter.format(date);

  /// Returns a human-friendly relative date label.
  static String relativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return 'Today';
    if (dateOnly == yesterday) return 'Yesterday';
    return Formatters.date(date);
  }
}
