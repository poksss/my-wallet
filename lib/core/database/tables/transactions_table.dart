import 'package:drift/drift.dart';

import 'accounts_table.dart';
import 'categories_table.dart';
import 'recurring_transactions_table.dart';

@DataClassName('TransactionRow')
class Transactions extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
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
  TextColumn get recurringId => text().nullable().references(
        RecurringTransactions,
        #id,
        onDelete: KeyAction.setNull,
      )();
  IntColumn get transactionDate => integer()(); // Unix epoch ms UTC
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
