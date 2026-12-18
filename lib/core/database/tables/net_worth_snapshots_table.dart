import 'package:drift/drift.dart';

@DataClassName('NetWorthSnapshotRow')
class NetWorthSnapshots extends Table {
  @override
  String get tableName => 'net_worth_snapshots';

  TextColumn get id => text()();
  TextColumn get snapshotDate => text().unique()(); // ISO YYYY-MM-DD
  IntColumn get liquidAssets => integer().withDefault(const Constant(0))();
  IntColumn get otherAssets => integer().withDefault(const Constant(0))();
  IntColumn get totalAssets => integer().withDefault(const Constant(0))();
  IntColumn get totalLiabilities => integer().withDefault(const Constant(0))();
  IntColumn get netWorth => integer().withDefault(const Constant(0))();
  TextColumn get source => text().customConstraint(
        "NOT NULL DEFAULT 'auto' CHECK(source IN ('auto', 'manual'))",
      )();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
