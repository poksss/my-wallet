enum ReportPeriodType {
  daily('Hari Ini'),
  monthly('Bulan Ini'),
  yearly('Tahun Ini');

  const ReportPeriodType(this.label);

  final String label;
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.categoryId,
    required this.categoryName,
    required this.icon,
    required this.colorHex,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  final String categoryId;
  final String categoryName;
  final String icon;
  final String colorHex;
  final int amount;
  final double percentage;
  final int transactionCount;
}

class MonthlyCashFlowPoint {
  const MonthlyCashFlowPoint({
    required this.year,
    required this.month,
    required this.label,
    required this.income,
    required this.expense,
  });

  final int year;
  final int month;
  final String label;
  final int income;
  final int expense;

  int get netCashFlow => income - expense;
}

class PeriodFinancialSummary {
  const PeriodFinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.previousIncome,
    required this.previousExpense,
    required this.savingsRate,
    required this.incomeChangePercent,
    required this.expenseChangePercent,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
  });

  final int totalIncome;
  final int totalExpense;
  final int previousIncome;
  final int previousExpense;
  final double? savingsRate;
  final double? incomeChangePercent;
  final double? expenseChangePercent;
  final List<CategoryBreakdownItem> expenseBreakdown;
  final List<CategoryBreakdownItem> incomeBreakdown;

  int get netCashFlow => totalIncome - totalExpense;
}

class NetWorthHistoryPoint {
  const NetWorthHistoryPoint({
    required this.dateIso,
    required this.label,
    required this.liquidAssets,
    required this.otherAssets,
    required this.totalLiabilities,
    required this.netWorth,
  });

  final String dateIso;
  final String label;
  final int liquidAssets;
  final int otherAssets;
  final int totalLiabilities;
  final int netWorth;
}
