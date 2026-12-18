import 'package:drift/drift.dart';

import '../constants/app_constants.dart';
import '../constants/default_categories.dart';
import 'database_connection.dart';
import 'tables/all_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    RecurringTransactions,
    Transactions,
    Budgets,
    Assets,
    AssetValuations,
    Liabilities,
    LiabilityPayments,
    FinancialGoals,
    GoalContributions,
    NetWorthSnapshots,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? openEncryptedDatabase());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => AppConstants.databaseSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexesAndViews();
          await _seedInitialData();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Incremental migrations (v1 -> v2 -> ...) will be registered here
          // following docs/10-database-evolution.md. Never drop/recreate tables.
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  Future<void> _createIndexesAndViews() async {
    // Accounts & Categories indexes
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_accounts_active_sort '
      'ON accounts(is_active, sort_order);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_categories_type_active '
      'ON categories(type, is_active, sort_order);',
    );

    // Transactions covering & partial indexes
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_date '
      'ON transactions(transaction_date DESC, created_at DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_account_type '
      'ON transactions(account_id, type, amount);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_to_account_type '
      'ON transactions(to_account_id, type, amount) '
      'WHERE to_account_id IS NOT NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_type_date_cat '
      'ON transactions(type, transaction_date, category_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_recurring_date '
      'ON transactions(recurring_id, transaction_date) '
      'WHERE recurring_id IS NOT NULL;',
    );

    // Budgets partial unique indexes (handles SQLite NULL uniqueness)
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_budgets_overall_period '
      'ON budgets(year, month) WHERE category_id IS NULL;',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_budgets_category_period '
      'ON budgets(category_id, year, month) WHERE category_id IS NOT NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_budgets_year_month '
      'ON budgets(year, month);',
    );

    // Recurring, Assets, Liabilities, Goals, Net Worth indexes
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_recurring_active_next '
      'ON recurring_transactions(is_active, next_run_date);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_assets_active_nw '
      'ON assets(is_active, include_in_net_worth, category);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_asset_valuations_asset_date '
      'ON asset_valuations(asset_id, valuation_date DESC, created_at DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_liabilities_active_nw '
      'ON liabilities(is_active, include_in_net_worth);',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_liability_payments_txn '
      'ON liability_payments(transaction_id) WHERE transaction_id IS NOT NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_liability_payments_liab_date '
      'ON liability_payments(liability_id, payment_date DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_goals_status_target_date '
      'ON financial_goals(status, target_date);',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_goal_contributions_txn '
      'ON goal_contributions(transaction_id) WHERE transaction_id IS NOT NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_goal_contributions_goal_date '
      'ON goal_contributions(goal_id, contribution_date DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_net_worth_snapshots_date '
      'ON net_worth_snapshots(snapshot_date DESC);',
    );

    // Derived Account Balances View (Single Source of Truth)
    await customStatement('''
      CREATE VIEW IF NOT EXISTS v_account_balances AS
      SELECT
        a.id AS account_id,
        a.opening_balance
        + COALESCE((
            SELECT SUM(CASE
              WHEN t.type = 'income' THEN t.amount
              WHEN t.type = 'expense' THEN -t.amount
              WHEN t.type = 'transfer' THEN -t.amount
              ELSE 0
            END)
            FROM transactions t
            WHERE t.account_id = a.id
          ), 0)
        + COALESCE((
            SELECT SUM(t.amount)
            FROM transactions t
            WHERE t.to_account_id = a.id AND t.type = 'transfer'
          ), 0) AS current_balance
      FROM accounts a;
    ''');
  }

  Future<void> _seedInitialData() async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    await batch((b) {
      b.insertAll(
        categories,
        [
          for (final seed in DefaultCategories.all)
            CategoriesCompanion.insert(
              id: seed.id,
              name: seed.name,
              type: seed.type,
              icon: Value(seed.icon),
              colorHex: Value(seed.colorHex),
              isSystem: Value(seed.isSystem),
              sortOrder: Value(seed.sortOrder),
              createdAt: now,
              updatedAt: now,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      b.insertAll(
        appSettings,
        [
          AppSettingsCompanion.insert(
            key: AppConstants.settingCurrencyCode,
            value: AppConstants.defaultCurrencyCode,
            updatedAt: now,
          ),
          AppSettingsCompanion.insert(
            key: AppConstants.settingThemeMode,
            value: 'system',
            updatedAt: now,
          ),
          AppSettingsCompanion.insert(
            key: AppConstants.settingPrivacyMode,
            value: 'false',
            updatedAt: now,
          ),
          AppSettingsCompanion.insert(
            key: AppConstants.settingAutoLockSeconds,
            value: '60',
            updatedAt: now,
          ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  /// Queries derived balance for a single account from `v_account_balances`.
  Future<int?> getAccountBalance(String accountId) async {
    final rows = await customSelect(
      'SELECT current_balance FROM v_account_balances WHERE account_id = ?',
      variables: [Variable.withString(accountId)],
      readsFrom: {accounts, transactions},
    ).get();
    if (rows.isEmpty) return null;
    return rows.first.read<int>('current_balance');
  }

  /// Reactively watches derived balances for all accounts as `{accountId: balance}`.
  Stream<Map<String, int>> watchAccountBalances() {
    return customSelect(
      'SELECT account_id, current_balance FROM v_account_balances',
      readsFrom: {accounts, transactions},
    ).watch().map((rows) {
      return {
        for (final row in rows)
          row.read<String>('account_id'): row.read<int>('current_balance'),
      };
    });
  }
}
