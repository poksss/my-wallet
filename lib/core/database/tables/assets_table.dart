import 'package:drift/drift.dart';

@DataClassName('AssetRow')
class Assets extends Table {
  @override
  String get tableName => 'assets';

  TextColumn get id => text()();
  TextColumn get name => text().customConstraint('NOT NULL CHECK(length(trim(name)) > 0)')();
  TextColumn get category => text().customConstraint(
        "NOT NULL CHECK(category IN ('gold', 'stock', 'mutual_fund', 'crypto', 'vehicle', 'property', 'other'))",
      )();
  IntColumn get purchaseValue => integer()
      .customConstraint('NOT NULL DEFAULT 0 CHECK(purchase_value >= 0)')();
  IntColumn get currentValue => integer()
      .customConstraint('NOT NULL DEFAULT 0 CHECK(current_value >= 0)')();
  RealColumn get quantity => real().nullable()();
  TextColumn get unitLabel => text().nullable()();
  TextColumn get acquiredDate => text().nullable()(); // ISO YYYY-MM-DD
  BoolColumn get includeInNetWorth =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
