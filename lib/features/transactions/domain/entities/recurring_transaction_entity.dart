import 'transaction_entity.dart';

enum RecurringFrequency {
  daily('daily', 'Harian'),
  weekly('weekly', 'Mingguan'),
  monthly('monthly', 'Bulanan'),
  yearly('yearly', 'Tahunan');

  const RecurringFrequency(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static RecurringFrequency fromDb(String value) =>
      RecurringFrequency.values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => RecurringFrequency.monthly,
      );
}

class RecurringTransactionEntity {
  const RecurringTransactionEntity({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.accountName,
    required this.frequency,
    required this.intervalCount,
    required this.startDate,
    required this.nextRunDate,
    required this.autoCreate,
    required this.isActive,
    this.toAccountId,
    this.categoryId,
    this.categoryName,
    this.endDate,
    this.note,
  });

  final String id;
  final String title;
  final TransactionType type;
  final int amount;
  final String accountId;
  final String accountName;
  final String? toAccountId;
  final String? categoryId;
  final String? categoryName;
  final RecurringFrequency frequency;
  final int intervalCount;
  final String startDate;
  final String? endDate;
  final String nextRunDate;
  final bool autoCreate;
  final bool isActive;
  final String? note;
}
