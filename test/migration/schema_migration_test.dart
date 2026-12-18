import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/core/error/app_exception.dart';
import 'package:my_wallet/features/backup/data/services/backup_migrator.dart';

void main() {
  test('Database Schema v1 passes PRAGMA integrity_check, foreign_key_check, and registers all 13 tables + view', () async {
    final db = AppDatabase.forTesting(openInMemoryDatabase());

    // Trigger database open & onCreate
    final settings = await db.select(db.appSettings).get();
    expect(settings, isNotEmpty);

    final fkPragma = await db.customSelect('PRAGMA foreign_keys;').getSingle();
    expect(fkPragma.data.values.first, 1);

    final integrity = await db.customSelect('PRAGMA integrity_check;').getSingle();
    expect(integrity.data.values.first, 'ok');

    final fkViolations = await db.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);

    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get();
    final tableNames = tables.map((r) => r.read<String>('name')).toSet();

    expect(
      tableNames,
      containsAll([
        'accounts',
        'app_settings',
        'asset_valuations',
        'assets',
        'budgets',
        'categories',
        'financial_goals',
        'goal_contributions',
        'liabilities',
        'liability_payments',
        'net_worth_snapshots',
        'recurring_transactions',
        'transactions',
      ]),
    );

    final views = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'view'")
        .get();
    expect(
      views.map((r) => r.read<String>('name')),
      contains('v_account_balances'),
    );

    await db.close();
  });

  test('BackupPayloadMigrator runs incremental v1 -> v2 -> v3 steps and rejects future schema versions', () {
    final migrator = BackupPayloadMigrator(
      currentSchemaVersion: 3,
      steps: {
        1: (payload) {
          final next = Map<String, dynamic>.from(payload);
          final tables = Map<String, dynamic>.from(next['tables'] as Map);
          tables['transaction_splits'] = const <Map<String, dynamic>>[];
          next['tables'] = tables;
          return next;
        },
        2: (payload) {
          final next = Map<String, dynamic>.from(payload);
          final tables = Map<String, dynamic>.from(next['tables'] as Map);
          tables['transaction_attachments'] = const <Map<String, dynamic>>[];
          next['tables'] = tables;
          return next;
        },
      },
    );

    final migrated = migrator.migrateIfNeeded(
      payload: {
        'metadata': {'db_schema_version': 1},
        'tables': {'accounts': []},
      },
      backupSchemaVersion: 1,
    );

    final tables = migrated['tables'] as Map<String, dynamic>;
    expect(tables.containsKey('transaction_splits'), isTrue);
    expect(tables.containsKey('transaction_attachments'), isTrue);

    expect(
      () => migrator.migrateIfNeeded(
        payload: {'metadata': {}, 'tables': {}},
        backupSchemaVersion: 4,
      ),
      throwsA(isA<ValidationException>()),
    );
  });
}
