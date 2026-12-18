import 'package:drift/drift.dart';

import 'categories_table.dart';

@DataClassName('BudgetRow')
class Budgets extends Table {
  @override
  String get tableName => 'budgets';

  TextColumn get id => text()();
  TextColumn get categoryId => text().nullable().references(
        Categories,
        #id,
        onDelete: KeyAction.restrict,
      )();
  IntColumn get year =>
      integer().customConstraint('NOT NULL CHECK(year >= 2000 AND year <= 2100)')();
  IntColumn get month =>
      integer().customConstraint('NOT NULL CHECK(month >= 1 AND month <= 12)')();
  IntColumn get limitAmount =>
      integer().customConstraint('NOT NULL CHECK(limit_amount > 0)')();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
