import 'package:drift/drift.dart';

import 'liabilities_table.dart';
import 'transactions_table.dart';

@DataClassName('LiabilityPaymentRow')
class LiabilityPayments extends Table {
  @override
  String get tableName => 'liability_payments';

  TextColumn get id => text()();
  TextColumn get liabilityId => text().references(
        Liabilities,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get transactionId => text().nullable().references(
        Transactions,
        #id,
        onDelete: KeyAction.setNull,
      )();
  IntColumn get principalAmount =>
      integer().customConstraint('NOT NULL CHECK(principal_amount > 0)')();
  IntColumn get interestAmount => integer()
      .customConstraint('NOT NULL DEFAULT 0 CHECK(interest_amount >= 0)')();
  TextColumn get paymentDate => text()(); // ISO YYYY-MM-DD
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
