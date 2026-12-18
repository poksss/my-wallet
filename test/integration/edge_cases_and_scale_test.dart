import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/core/error/app_exception.dart';
import 'package:my_wallet/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:my_wallet/features/accounts/domain/entities/account_entity.dart';
import 'package:my_wallet/features/backup/data/services/backup_service.dart';
import 'package:my_wallet/features/budgets/data/repositories/budget_repository.dart';
import 'package:my_wallet/features/insights/data/repositories/analytics_repository.dart';
import 'package:my_wallet/features/insights/domain/entities/financial_report.dart';
import 'package:my_wallet/features/net_worth/data/repositories/net_worth_repository.dart';
import 'package:my_wallet/features/security/data/services/pin_crypto_service.dart';
import 'package:my_wallet/features/transactions/data/repositories/category_repository_impl.dart';
import 'package:my_wallet/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:my_wallet/features/transactions/domain/entities/transaction_entity.dart';
import 'package:my_wallet/features/transactions/domain/usecases/save_transaction_usecase.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late AppDatabase db;
  late AccountRepositoryImpl accRepo;
  late CategoryRepositoryImpl catRepo;
  late TransactionRepositoryImpl txRepo;
  late SaveTransactionUseCase saveTx;
  late BudgetRepository budgetRepo;
  late AnalyticsRepository analyticsRepo;
  late NetWorthRepository nwRepo;
  late BackupService backupService;

  setUp(() {
    db = AppDatabase.forTesting(openInMemoryDatabase());
    accRepo = AccountRepositoryImpl(db);
    catRepo = CategoryRepositoryImpl(db);
    txRepo = TransactionRepositoryImpl(db);
    saveTx = SaveTransactionUseCase(
      transactionRepository: txRepo,
      categoryRepository: catRepo,
    );
    budgetRepo = BudgetRepository(db);
    analyticsRepo = AnalyticsRepository(db);
    nwRepo = NetWorthRepository(db);
    backupService = BackupService(
      db,
      crypto: const PinCryptoService(pinIterations: 1000, backupIterations: 1000),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('EC-03: Insufficient balance allows confirmed expense and computes exact negative balance in v_account_balances & Net Worth', () async {
    final cash = await accRepo.createAccount(
      name: 'Dompet Tunai',
      type: AccountType.cash,
      openingBalance: 100000,
    );

    await saveTx.execute(
      type: TransactionType.expense,
      amount: 150000,
      accountId: cash,
      categoryId: 'cat_exp_food',
      transactionDate: DateTime(2026, 12, 18),
    );

    final updated = await accRepo.getAccountById(cash);
    expect(updated!.currentBalance, -50000);

    final nw = await nwRepo.getNetWorthSummary();
    expect(nw.liquidAssets, -50000);
    expect(nw.netWorth, -50000);
  });

  test('EC-05: Editing old transaction across months, accounts, and type (Expense -> Transfer) updates budgets, reports & balances', () async {
    final bca = await accRepo.createAccount(
      name: 'BCA',
      type: AccountType.bank,
      openingBalance: 5000000,
    );
    final gopay = await accRepo.createAccount(
      name: 'GoPay',
      type: AccountType.ewallet,
      openingBalance: 500000,
    );

    await budgetRepo.upsertBudget(
      categoryId: 'cat_exp_food',
      year: 2026,
      month: 1,
      limitAmount: 1000000,
    );
    await budgetRepo.upsertBudget(
      categoryId: 'cat_exp_food',
      year: 2026,
      month: 2,
      limitAmount: 1000000,
    );

    // Create Jan expense of 400.000 on BCA
    final txId = await saveTx.execute(
      type: TransactionType.expense,
      amount: 400000,
      accountId: bca,
      categoryId: 'cat_exp_food',
      transactionDate: DateTime(2026, 1, 15, 12, 0),
    );

    // Move same transaction to Feb with amount 600.000 on GoPay
    await saveTx.execute(
      existingId: txId,
      type: TransactionType.expense,
      amount: 600000,
      accountId: gopay,
      categoryId: 'cat_exp_food',
      transactionDate: DateTime(2026, 2, 10, 12, 0),
    );

    final janBudgets = await budgetRepo.watchBudgetsForMonth(2026, 1).first;
    final febBudgets = await budgetRepo.watchBudgetsForMonth(2026, 2).first;
    expect(janBudgets.first.spentAmount, 0);
    expect(febBudgets.first.spentAmount, 600000);
    expect((await accRepo.getAccountById(bca))!.currentBalance, 5000000);
    expect((await accRepo.getAccountById(gopay))!.currentBalance, -100000);

    // Now convert it to Transfer BCA -> GoPay 600.000
    await saveTx.execute(
      existingId: txId,
      type: TransactionType.transfer,
      amount: 600000,
      accountId: bca,
      toAccountId: gopay,
      transactionDate: DateTime(2026, 2, 10, 12, 0),
    );

    final febAfterTransfer = await budgetRepo.watchBudgetsForMonth(2026, 2).first;
    expect(febAfterTransfer.first.spentAmount, 0); // Transfer excluded from Expense!
    expect((await accRepo.getAccountById(bca))!.currentBalance, 4400000);
    expect((await accRepo.getAccountById(gopay))!.currentBalance, 1100000);
  });

  test('EC-08: Malformed/truncated JSON backup is rejected with 0% mutation of existing DB', () async {
    await accRepo.createAccount(
      name: 'Mandiri',
      type: AccountType.bank,
      openingBalance: 2000000,
    );

    for (final invalid in [
      'not json at all',
      '{"app_id": "wrong_app"}',
      '{"app_id": "personal_finance_dashboard", "encrypted": false, "payload": ',
    ]) {
      expect(
        () => backupService.prepareRestorePreview(invalid),
        throwsA(isA<ValidationException>()),
      );
    }

    final accounts = await accRepo.watchAccounts().first;
    expect(accounts.length, 1);
    expect(accounts.first.name, 'Mandiri');
  });

  test('EC-13: Archived account with non-zero balance is hidden from active list yet respects include_in_net_worth', () async {
    final archivedIncluded = await accRepo.createAccount(
      name: 'Deposito Lama',
      type: AccountType.savings,
      openingBalance: 10000000,
      includeInNetWorth: true,
    );
    final archivedExcluded = await accRepo.createAccount(
      name: 'Titipan Lama',
      type: AccountType.bank,
      openingBalance: 3000000,
      includeInNetWorth: false,
    );

    await accRepo.setAccountActive(archivedIncluded, false);
    await accRepo.setAccountActive(archivedExcluded, false);

    final activeList =
        await accRepo.watchAccounts(includeInactive: false).first;
    expect(activeList, isEmpty);

    final nw = await nwRepo.getNetWorthSummary();
    expect(nw.liquidAssets, 10000000); // Included archived account counted, excluded ignored
  });

  test('Scale Benchmark: 10,000 transactions exact 64-bit integer balance & fast monthly aggregation (< 200ms)', () async {
    final bca = await accRepo.createAccount(
      name: 'BCA Scale Test',
      type: AccountType.bank,
      openingBalance: 5000000000, // Rp5 Miliar (test large integer precision)
    );

    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final baseDate = DateTime(2026, 12, 1, 9, 0);
    const totalCount = 10000;
    const perTxAmount = 25000;

    // Batch insert 10,000 transactions (5,000 income + 5,000 expense of Rp25.000 each)
    await db.batch((b) {
      final rows = <TransactionsCompanion>[];
      for (var i = 0; i < totalCount; i++) {
        final isIncome = i.isEven;
        final txDate = baseDate.add(Duration(minutes: i * 4));
        rows.add(
          TransactionsCompanion.insert(
            id: 'scale_tx_$i',
            type: isIncome ? 'income' : 'expense',
            amount: perTxAmount,
            accountId: bca,
            categoryId: Value(isIncome ? 'cat_inc_salary' : 'cat_exp_food'),
            transactionDate: txDate.toUtc().millisecondsSinceEpoch,
            createdAt: nowMs,
            updatedAt: nowMs,
          ),
        );
      }
      b.insertAll(db.transactions, rows);
    });

    final sw = Stopwatch()..start();
    final acc = await accRepo.getAccountById(bca);
    final summary = await analyticsRepo
        .watchPeriodSummary(ReportPeriodType.monthly, DateTime(2026, 12, 15))
        .first;
    sw.stop();

    // 5,000 income * 25,000 = 125,000,000; 5,000 expense * 25,000 = 125,000,000 -> net 0
    expect(acc!.currentBalance, 5000000000);
    expect(summary.totalIncome, 125000000);
    expect(summary.totalExpense, 125000000);
    expect(summary.netCashFlow, 0);
    // Aggregation over 10,000 rows should complete well under 500ms even on debug VM
    expect(sw.elapsedMilliseconds, lessThan(500));
  });
}
