import 'package:drift/drift.dart';

import 'assets_table.dart';

@DataClassName('AssetValuationRow')
class AssetValuations extends Table {
  @override
  String get tableName => 'asset_valuations';

  TextColumn get id => text()();
  TextColumn get assetId => text().references(
        Assets,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get valuationAmount =>
      integer().customConstraint('NOT NULL CHECK(valuation_amount >= 0)')();
  TextColumn get valuationDate => text()(); // ISO YYYY-MM-DD
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
