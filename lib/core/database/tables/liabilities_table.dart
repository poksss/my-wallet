import 'package:drift/drift.dart';

@DataClassName('LiabilityRow')
class Liabilities extends Table {
  @override
  String get tableName => 'liabilities';

  TextColumn get id => text()();
  TextColumn get name => text().customConstraint('NOT NULL CHECK(length(trim(name)) > 0)')();
  TextColumn get type => text().customConstraint(
        "NOT NULL CHECK(type IN ('loan', 'installment', 'credit_card', 'personal_debt', 'other'))",
      )();
  IntColumn get initialAmount =>
      integer().customConstraint('NOT NULL CHECK(initial_amount > 0)')();
  IntColumn get remainingAmount =>
      integer().customConstraint('NOT NULL CHECK(remaining_amount >= 0)')();
  IntColumn get interestRateBps => integer().nullable()();
  TextColumn get dueDate => text().nullable()(); // ISO YYYY-MM-DD
  BoolColumn get includeInNetWorth =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
