enum BudgetStatus { onTrack, warning, exceeded }

/// Pure financial math helpers following `docs/05-business-logic.md`.
/// Zero division-by-zero risks (`null` returned for undefined ratios).
abstract final class FinancialMath {
  /// Savings Rate (%) = (income - expense) / income * 100.
  /// Returns `null` (N/A) when `income <= 0`.
  static double? savingsRate({
    required int income,
    required int expense,
  }) {
    if (income <= 0) return null;
    return ((income - expense) * 100) / income;
  }

  /// Budget Usage (%) = spent / limit * 100.
  /// Returns `null` if `limit <= 0`.
  static double? budgetUsagePercent({
    required int spent,
    required int limit,
  }) {
    if (limit <= 0) return null;
    return (spent / limit) * 100.0;
  }

  /// Classifies budget usage: `< 80%` onTrack, `80%..100%` warning, `> 100%` exceeded.
  static BudgetStatus classifyBudgetStatus(double usagePercent) {
    if (usagePercent > 100.0) return BudgetStatus.exceeded;
    if (usagePercent >= 80.0) return BudgetStatus.warning;
    return BudgetStatus.onTrack;
  }

  /// Month-over-month or return percentage change: `(current - previous) / previous * 100`.
  /// Returns `null` when `previous == 0`.
  static double? percentageChange({
    required int current,
    required int previous,
  }) {
    if (previous == 0) return null;
    return ((current - previous) / previous.abs()) * 100.0;
  }

  /// Required monthly saving to reach a financial goal before [targetDate].
  /// Returns `0` if already achieved, or `null` if [targetDate] is in the past or today.
  static int? requiredMonthlySaving({
    required int remainingAmount,
    required DateTime targetDate,
    DateTime? now,
  }) {
    if (remainingAmount <= 0) return 0;
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final dueDate = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final daysRemaining = dueDate.difference(todayDate).inDays;
    if (daysRemaining <= 0) return null;
    final monthsRemaining = (daysRemaining / 30).ceil().clamp(1, 1200);
    return (remainingAmount / monthsRemaining).ceil();
  }

  /// Formats a nullable percentage cleanly in Indonesian locale (e.g. `55,0%` or `N/A`).
  static String formatPercent(double? value, {int decimals = 1}) {
    if (value == null || !value.isFinite) return 'N/A';
    return '${value.toStringAsFixed(decimals).replaceAll('.', ',')}%';
  }
}
