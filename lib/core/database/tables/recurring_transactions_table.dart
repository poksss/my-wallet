import 'package:drift/drift.dart';

import 'accounts_table.dart';
import 'categories_table.dart';

@DataClassName('RecurringTransactionRow')
class RecurringTransactions extends Table {
  @override
  String get tableName => 'recurring_transactions';

  TextColumn get id => text()();
  TextColumn get title => text().customConstraint('NOT NULL CHECK(length(trim(title)) > 0)')();
  TextColumn get type => text().customConstraint(
        "NOT NULL CHECK(type IN ('income', 'expense', 'transfer'))",
      )();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK(amount > 0)')();
  TextColumn get accountId => text().references(
        Accounts,
        #id,
        onDelete: KeyAction.restrict,
      )();
  TextColumn get toAccountId => text().nullable().references(
        Accounts,
        #id,
        onDelete: KeyAction.restrict,
      )();
  TextColumn get categoryId => text().nullable().references(
        Categories,
        #id,
        onDelete: KeyAction.restrict,
      )();
  TextColumn get frequency => text().customConstraint(
        "NOT NULL CHECK(frequency IN ('daily', 'weekly', 'monthly', 'yearly'))",
      )();
  IntColumn get intervalCount => integer()
      .customConstraint('NOT NULL DEFAULT 1 CHECK(interval_count >= 1)')();
  TextColumn get startDate => text()(); // ISO YYYY-MM-DD
  TextColumn get endDate => text().nullable()(); // ISO YYYY-MM-DD
  TextColumn get nextRunDate => text()(); // ISO YYYY-MM-DD
  BoolColumn get autoCreate => boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK((type = 'transfer' AND to_account_id IS NOT NULL AND to_account_id != account_id AND category_id IS NULL) OR (type IN ('income', 'expense') AND to_account_id IS NULL AND category_id IS NOT NULL))",
      ];
}
