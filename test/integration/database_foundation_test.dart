import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/core/constants/default_categories.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(openInMemoryDatabase());
  });

  tearDown(() async {
    await db.close();
  });

  test('creates all 13 tables, v_account_balances view, and seeds defaults', () async {
    final tables = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    ).get();
    final tableNames = tables.map((r) => r.read<String>('name')).toSet();

    expect(
      tableNames,
      containsAll([
        'accounts',
        'categories',
        'transactions',
        'budgets',
        'recurring_transactions',
        'assets',
        'asset_valuations',
        'liabilities',
        'liability_payments',
        'financial_goals',
        'goal_contributions',
        'net_worth_snapshots',
        'app_settings',
      ]),
    );

    final seededCategories = await db.select(db.categories).get();
    expect(seededCategories.length, DefaultCategories.all.length);

    final settings = await db.select(db.appSettings).get();
    expect(settings.any((s) => s.key == 'currency_code' && s.value == 'IDR'), isTrue);
  });

  test('v_account_balances computes Opening + Income - Expense + Transfer In - Transfer Out', () async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc_bca',
            name: 'BCA Utama',
            type: 'bank',
            openingBalance: const Value(5000000),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc_gopay',
            name: 'GoPay',
            type: 'ewallet',
            openingBalance: const Value(250000),
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Income +9.200.000 to BCA
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx_1',
            type: 'income',
            amount: 9200000,
            accountId: 'acc_bca',
            categoryId: const Value('cat_inc_salary'),
            transactionDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Expense -1.200.000 from BCA
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx_2',
            type: 'expense',
            amount: 1200000,
            accountId: 'acc_bca',
            categoryId: const Value('cat_exp_bills'),
            transactionDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Transfer 500.000 from BCA -> GoPay
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx_3',
            type: 'transfer',
            amount: 500000,
            accountId: 'acc_bca',
            toAccountId: const Value('acc_gopay'),
            transactionDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    expect(await db.getAccountBalance('acc_bca'), 12500000);
    expect(await db.getAccountBalance('acc_gopay'), 750000);
  });

  test('enforces CHECK constraints and partial unique indexes', () async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc_1',
            name: 'Cash',
            type: 'cash',
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Reject zero/negative amount
    await expectLater(
      db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              id: 'tx_bad_amt',
              type: 'expense',
              amount: 0,
              accountId: 'acc_1',
              categoryId: const Value('cat_exp_food'),
              transactionDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(isA<Exception>()),
    );

    // Reject transfer to same account
    await expectLater(
      db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              id: 'tx_same_acc',
              type: 'transfer',
              amount: 10000,
              accountId: 'acc_1',
              toAccountId: const Value('acc_1'),
              transactionDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(isA<Exception>()),
    );

    // Partial unique index prevents duplicate overall monthly budget (category_id IS NULL)
    await db.into(db.budgets).insert(
          BudgetsCompanion.insert(
            id: 'b_1',
            year: 2026,
            month: 12,
            limitAmount: 5500000,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await expectLater(
      db.into(db.budgets).insert(
            BudgetsCompanion.insert(
              id: 'b_2',
              year: 2026,
              month: 12,
              limitAmount: 6000000,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(isA<Exception>()),
    );

    // Foreign key RESTRICT prevents deleting account with transactions
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx_ok',
            type: 'expense',
            amount: 25000,
            accountId: 'acc_1',
            categoryId: const Value('cat_exp_food'),
            transactionDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await expectLater(
      (db.delete(db.accounts)..where((a) => a.id.equals('acc_1'))).go(),
      throwsA(isA<Exception>()),
    );
  });
}
