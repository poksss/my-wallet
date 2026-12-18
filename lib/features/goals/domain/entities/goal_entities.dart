import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/financial_math.dart';

enum GoalStatus {
  active('active', 'Aktif'),
  completed('completed', 'Tercapai'),
  archived('archived', 'Diarsipkan');

  const GoalStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static GoalStatus fromDb(String value) => GoalStatus.values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => GoalStatus.active,
      );
}

class FinancialGoalEntity {
  const FinancialGoalEntity({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.collectedAmount,
    required this.status,
    this.targetDate,
    this.linkedAccountId,
    this.linkedAccountName,
    this.completedAt,
    this.note,
  });

  final String id;
  final String name;
  final int targetAmount;
  final int collectedAmount;
  final String? targetDate;
  final String? linkedAccountId;
  final String? linkedAccountName;
  final GoalStatus status;
  final int? completedAt;
  final String? note;

  int get remainingAmount =>
      (targetAmount - collectedAmount).clamp(0, targetAmount);

  double get progressPercent =>
      targetAmount > 0 ? (collectedAmount * 100.0) / targetAmount : 0.0;

  int? requiredMonthlySaving({DateTime? now}) {
    if (targetDate == null) return null;
    return FinancialMath.requiredMonthlySaving(
      remainingAmount: remainingAmount,
      targetDate: AppDateUtils.parseIsoDate(targetDate!),
      now: now,
    );
  }
}

class GoalContributionEntity {
  const GoalContributionEntity({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.contributionDate,
    this.transactionId,
    this.note,
  });

  final String id;
  final String goalId;
  final String? transactionId;
  final int amount;
  final String contributionDate;
  final String? note;
}
