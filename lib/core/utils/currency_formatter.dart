import 'package:intl/intl.dart';

/// Formats integer Rupiah (IDR) values with zero floating-point precision loss.
abstract final class CurrencyFormatter {
  static const String maskedPlaceholder = 'Rp ••••••';

  static final NumberFormat _idrNumberFormat = NumberFormat.decimalPattern('id_ID');

  /// Formats e.g. `1250000` -> `Rp1.250.000`, `-50000` -> `-Rp50.000`.
  static String formatIdr(int amount, {bool masked = false}) {
    if (masked) return maskedPlaceholder;
    final prefix = amount < 0 ? '-Rp' : 'Rp';
    return '$prefix${_idrNumberFormat.format(amount.abs())}';
  }

  /// Formats with explicit sign: `+Rp1.500.000`, `-Rp85.000`, `Rp0`.
  static String formatSignedIdr(int amount, {bool masked = false}) {
    if (masked) return maskedPlaceholder;
    if (amount > 0) return '+Rp${_idrNumberFormat.format(amount)}';
    if (amount < 0) return '-Rp${_idrNumberFormat.format(amount.abs())}';
    return 'Rp0';
  }

  /// Compact chart/card format: `Rp12,5 jt`, `Rp1,2 M`, `Rp750 rb`.
  static String formatCompactIdr(int amount, {bool masked = false}) {
    if (masked) return 'Rp •••';
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000000) {
      return '${sign}Rp${_trimDecimal(abs / 1000000000)} M';
    }
    if (abs >= 1000000) {
      return '${sign}Rp${_trimDecimal(abs / 1000000)} jt';
    }
    if (abs >= 1000) {
      return '${sign}Rp${_trimDecimal(abs / 1000)} rb';
    }
    return '${sign}Rp$abs';
  }

  /// Formats digits only with thousand separators: `1250000` -> `1.250.000`.
  static String formatNumberOnly(int amount) {
    return _idrNumberFormat.format(amount);
  }

  /// Parses formatted Rupiah text safely into a non-negative integer.
  static int parseIdr(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return int.tryParse(digits) ?? 0;
  }

  static String _trimDecimal(double value) {
    final fixed = value.toStringAsFixed(1);
    final trimmed = fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
    return trimmed.replaceAll('.', ',');
  }
}
