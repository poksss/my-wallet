import 'package:drift/drift.dart';

import 'accounts_table.dart';

@DataClassName('FinancialGoalRow')
class FinancialGoals extends Table {
  @override
  String get tableName => 'financial_goals';

  TextColumn get id => text()();
  TextColumn get name => text().customConstraint('NOT NULL CHECK(length(trim(name)) > 0)')();
  IntColumn get targetAmount =>
      integer().customConstraint('NOT NULL CHECK(target_amount > 0)')();
  TextColumn get targetDate => text().nullable()(); // ISO YYYY-MM-DD
  TextColumn get linkedAccountId => text().nullable().references(
        Accounts,
        #id,
        onDelete: KeyAction.setNull,
      )();
  TextColumn get status => text().customConstraint(
        "NOT NULL DEFAULT 'active' CHECK(status IN ('active', 'completed', 'archived'))",
      )();
  TextColumn get icon => text().nullable()();
  TextColumn get colorHex => text().nullable()();
  IntColumn get completedAt => integer().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
