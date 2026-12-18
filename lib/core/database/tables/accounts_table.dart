import 'package:drift/drift.dart';

@DataClassName('AccountRow')
class Accounts extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();
  TextColumn get name => text().customConstraint('NOT NULL CHECK(length(trim(name)) > 0)')();
  TextColumn get type => text().customConstraint(
        "NOT NULL CHECK(type IN ('bank', 'ewallet', 'cash', 'savings'))",
      )();
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  TextColumn get icon => text().nullable()();
  TextColumn get colorHex => text().nullable()();
  BoolColumn get includeInNetWorth =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'UNIQUE(name COLLATE NOCASE)',
      ];
}
