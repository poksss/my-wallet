import 'package:drift/drift.dart';

import 'financial_goals_table.dart';
import 'transactions_table.dart';

@DataClassName('GoalContributionRow')
class GoalContributions extends Table {
  @override
  String get tableName => 'goal_contributions';

  TextColumn get id => text()();
  TextColumn get goalId => text().references(
        FinancialGoals,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get transactionId => text().nullable().references(
        Transactions,
        #id,
        onDelete: KeyAction.setNull,
      )();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK(amount != 0)')();
  TextColumn get contributionDate => text()(); // ISO YYYY-MM-DD
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
