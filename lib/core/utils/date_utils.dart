import 'package:intl/intl.dart';

/// Date & period utilities that preserve local calendar boundaries while storing UTC epoch ms.
abstract final class AppDateUtils {
  /// Returns half-open UTC epoch ms range `[startInclusive, endExclusive)` for a local day.
  static ({int startMs, int endMs}) dayRangeUtcMs(DateTime localDate) {
    final start = DateTime(localDate.year, localDate.month, localDate.day);
    final end = DateTime(localDate.year, localDate.month, localDate.day + 1);
    return (
      startMs: start.toUtc().millisecondsSinceEpoch,
      endMs: end.toUtc().millisecondsSinceEpoch,
    );
  }

  /// Returns half-open UTC epoch ms range `[startInclusive, endExclusive)` for a local calendar month.
  static ({int startMs, int endMs}) monthRangeUtcMs(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return (
      startMs: start.toUtc().millisecondsSinceEpoch,
      endMs: end.toUtc().millisecondsSinceEpoch,
    );
  }

  /// Returns half-open UTC epoch ms range `[startInclusive, endExclusive)` for a local calendar year.
  static ({int startMs, int endMs}) yearRangeUtcMs(int year) {
    final start = DateTime(year, 1, 1);
    final end = DateTime(year + 1, 1, 1);
    return (
      startMs: start.toUtc().millisecondsSinceEpoch,
      endMs: end.toUtc().millisecondsSinceEpoch,
    );
  }

  /// Formats a local [DateTime] into timezone-safe ISO date `YYYY-MM-DD`.
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses an ISO `YYYY-MM-DD` string into a local [DateTime] at midnight.
  static DateTime parseIsoDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid ISO date format: $isoDate');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String formatShortDate(DateTime date) {
    return DateFormat('d MMM yyyy', 'id_ID').format(date.toLocal());
  }

  static String formatMonthYear(int year, int month) {
    return DateFormat('MMMM yyyy', 'id_ID').format(DateTime(year, month, 1));
  }
}
