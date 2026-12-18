import '../../../../core/utils/financial_math.dart';

class BudgetProgressEntity {
  const BudgetProgressEntity({
    required this.id,
    required this.year,
    required this.month,
    required this.limitAmount,
    required this.spentAmount,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    this.categoryColorHex,
  });

  final String id;
  final String? categoryId; // null = Monthly Overall Budget
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColorHex;
  final int year;
  final int month;
  final int limitAmount;
  final int spentAmount;

  bool get isOverall => categoryId == null;

  int get remainingAmount => limitAmount - spentAmount;

  int get overBudgetAmount => spentAmount > limitAmount ? spentAmount - limitAmount : 0;

  double get usagePercent =>
      FinancialMath.budgetUsagePercent(spent: spentAmount, limit: limitAmount) ?? 0.0;

  BudgetStatus get status => FinancialMath.classifyBudgetStatus(usagePercent);
}
